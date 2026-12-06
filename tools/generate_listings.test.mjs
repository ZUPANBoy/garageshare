// Checks the estimated market listings: every model generation in the vehicle catalog gets
// listings, prices are plausible and fall with age and km, output is deterministic.
// Run: node --test generate_listings.test.mjs

import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { generate, familyOf, labelOf } from './generate_listings.mjs';

const catalog = JSON.parse(readFileSync(new URL('../app/assets/vehicle_catalog.json', import.meta.url), 'utf8'));
const listings = generate(catalog, '2026-12');
const median = (xs) => [...xs].sort((a, b) => a - b)[Math.floor(xs.length / 2)];

test('about 5000 listings, 40 per model generation, every model has a price family', () => {
  const models = catalog.makes.flatMap((m) => m.models.map((g) => [m.name, g.name]));
  for (const [make, model] of models) familyOf(make, model);
  assert.equal(listings.length, models.length * 40);
  assert.ok(listings.length >= 5000);
});

test('fields, label, unique ids, years inside the production range', () => {
  assert.equal(new Set(listings.map((l) => l.id)).size, listings.length);
  for (const l of listings) {
    assert.equal(l.label, labelOf(l.make, l.model));
    assert.equal(l.source, 'ocena');
    assert.equal(l.listedOn, '2026-12');
    assert.ok(l.priceEur >= 400 && l.priceEur < 150000, `${l.id} ${l.priceEur}`);
    assert.ok(l.odometerKm >= 1000 && l.odometerKm < 900000, `${l.id} ${l.odometerKm}`);
  }
  assert.equal(labelOf('Škoda', 'Octavia  II'), 'škoda octavia ii');
});

test('older generations are cheaper than newer ones of the same family', () => {
  const golf = (g) => median(listings.filter((l) => l.model === g).map((l) => l.priceEur));
  assert.ok(golf('Golf IV') < golf('Golf VI'));
  assert.ok(golf('Golf VI') < golf('Golf VIII'));
  assert.ok(golf('Golf IV') > 1000 && golf('Golf IV') < 3000);
});

test('engine: every listing has an engine of its generation, stronger engines cost more', () => {
  for (const l of listings) {
    const g = catalog.makes.find((m) => m.name === l.make).models.find((x) => x.name === l.model);
    assert.ok(g.engines.some((e) => e[0] === l.engine && e[2] === l.kw), `${l.id} ${l.engine}`);
  }
  // A 1999-2000 Golf IV 1.4 16V (55 kW, ~1.3k EUR real price) stays low; 1.9 TDI is worth more.
  const old = listings.filter((l) => l.model === 'Golf IV' && l.year <= 2000);
  const small = median(old.filter((l) => l.engine === '1.4 16V').map((l) => l.priceEur));
  const tdi = median(old.filter((l) => l.engine.startsWith('1.9 TDI')).map((l) => l.priceEur));
  assert.ok(small >= 700 && small <= 1600, `1.4 16V ${small}`);
  assert.ok(tdi > small, `TDI ${tdi}`);
});

test('same month gives the same file, a later month lowers prices', () => {
  assert.deepEqual(generate(catalog, '2026-12'), listings);
  const later = generate(catalog, '2027-12');
  const sum = (xs) => xs.reduce((a, l) => a + l.priceEur, 0);
  assert.ok(sum(later) < sum(listings));
});
