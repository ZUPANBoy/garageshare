// Loads seed/katalog.json (tasks, parts, suppliers, workshops) and seed/market_listings.json
// (estimated marketListings from generate_listings.mjs) into Firestore. The demo listings in
// katalog.json are only test data; they and listings missing from the new file are removed.
//
// Run:
//   1. Firebase console > Project settings > Service accounts > Generate new private key.
//      Save the JSON OUTSIDE this repository (it is a secret and must never be committed).
//   2. cd tools && npm install
//   3. Bash:        GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed.mjs
//      PowerShell:  $env:GOOGLE_APPLICATION_CREDENTIALS="C:\path\to\key.json"; node seed.mjs
//
// Local emulator instead (no key needed):
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node seed.mjs      (project demo-garageshare)
//
// Document ids come from the "id" field in the file; the "id" field itself is not stored.
// Running the script again overwrites the same documents (idempotent).

import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const COLLECTIONS = ['tasks', 'parts', 'suppliers', 'workshops', 'marketListings'];

const emulator = process.env.FIRESTORE_EMULATOR_HOST;
if (!emulator && !process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS to the path of the service account key (outside the repo),');
  console.error('or FIRESTORE_EMULATOR_HOST to seed the local emulator.');
  process.exit(1);
}

const here = dirname(fileURLToPath(import.meta.url));
const catalog = JSON.parse(await readFile(join(here, '..', 'seed', 'katalog.json'), 'utf8'));
const estimated = JSON.parse(await readFile(join(here, '..', 'seed', 'market_listings.json'), 'utf8'));
// The demo listings in katalog.json are test data only (widget tests); Firestore gets the estimates.
const demoListingIds = (catalog.marketListings ?? []).map((l) => l.id);
catalog.marketListings = estimated.marketListings;

initializeApp(emulator ? { projectId: 'demo-garageshare' } : { credential: applicationDefault() });
const db = getFirestore();

for (const name of COLLECTIONS) {
  const docs = catalog[name] ?? [];
  // A batch holds at most 500 writes.
  for (let i = 0; i < docs.length; i += 400) {
    const batch = db.batch();
    for (const { id, ...data } of docs.slice(i, i + 400)) {
      if (!id) throw new Error(`Document without id in ${name}`);
      batch.set(db.collection(name).doc(id), data);
    }
    await batch.commit();
  }
  console.log(`${name}: ${docs.length} documents`);
}
// Remove listings that are no longer in the file: the demo listings and estimates of an older
// file (e.g. when the number of listings per generation went down).
const keep = new Set(catalog.marketListings.map((l) => l.id));
const existing = await db.collection('marketListings').select().get();
const stale = [...new Set([...demoListingIds, ...existing.docs.map((d) => d.id)])].filter((id) => !keep.has(id));
for (let i = 0; i < stale.length; i += 400) {
  const batch = db.batch();
  for (const id of stale.slice(i, i + 400)) batch.delete(db.collection('marketListings').doc(id));
  await batch.commit();
}
console.log(`removed ${stale.length} old or demo listings`);
console.log('Done.');
