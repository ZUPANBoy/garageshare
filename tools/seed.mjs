// Loads seed/katalog.json into Firestore (collections tasks, parts, suppliers, workshops, marketListings).
//
// Run:
//   1. Firebase console > Project settings > Service accounts > Generate new private key.
//      Save the JSON OUTSIDE this repository (it is a secret and must never be committed).
//   2. cd tools && npm install
//   3. Bash:        GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed.mjs
//      PowerShell:  $env:GOOGLE_APPLICATION_CREDENTIALS="C:\path\to\key.json"; node seed.mjs
//
// Document ids come from the "id" field in the file; the "id" field itself is not stored.
// Running the script again overwrites the same documents (idempotent).

import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const COLLECTIONS = ['tasks', 'parts', 'suppliers', 'workshops', 'marketListings'];

if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS to the path of the service account key (outside the repo).');
  process.exit(1);
}

const here = dirname(fileURLToPath(import.meta.url));
const catalog = JSON.parse(await readFile(join(here, '..', 'seed', 'katalog.json'), 'utf8'));

initializeApp({ credential: applicationDefault() });
const db = getFirestore();

for (const name of COLLECTIONS) {
  const docs = catalog[name] ?? [];
  const batch = db.batch();
  for (const { id, ...data } of docs) {
    if (!id) throw new Error(`Document without id in ${name}`);
    batch.set(db.collection(name).doc(id), data);
  }
  await batch.commit();
  console.log(`${name}: ${docs.length} documents`);
}
console.log('Done.');
