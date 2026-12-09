// Tests for firestore.rules on the Firebase Local Emulator Suite (P8, NFR-04).
//
// Run from tools/:  npm install && npm test
// Starts the Firestore emulator with a demo project id; no real Firebase project is needed.
// Needs the Firebase CLI and Java 21 or newer on PATH (JAVA_HOME). PERMISSION_DENIED lines in the
// output are the expected denials of the negative tests.

import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} from 'firebase/firestore';

let env;
const future = () => Timestamp.fromMillis(Date.now() + 7 * 24 * 3600 * 1000);
const past = () => Timestamp.fromMillis(Date.now() - 24 * 3600 * 1000);

const alice = () => env.authenticatedContext('alice').firestore();
const bob = () => env.authenticatedContext('bob').firestore();
const anon = () => env.unauthenticatedContext().firestore();

const order = (overrides = {}) => ({
  userId: 'alice',
  vehicleId: 'v1',
  items: [{ partId: 'p1', name: 'Oljni filter', qty: 1, unitPriceEur: 8.5 }],
  totalEur: 8.5,
  vatEur: 1.53,
  deliveryAddress: 'Večna pot 113, Ljubljana',
  status: 'placed',
  createdAt: serverTimestamp(),
  ...overrides,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-garageshare',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/alice/vehicles/v1'), { make: 'VW', model: 'Golf IV', year: 2001, odometerKm: 214000 });
    await setDoc(doc(db, 'users/bob/vehicles/b1'), { make: 'BMW', model: '320d', year: 2006, odometerKm: 190000 });
    await setDoc(doc(db, 'tasks/t-olje'), { name: 'Menjava olja' });
    await setDoc(doc(db, 'workshops/w-skupnostna'), { name: 'W' });
    await setDoc(doc(db, 'marketListings/m1'), { make: 'VW', model: 'Golf IV', priceEur: 2000 });
    await setDoc(doc(db, 'orders/bobs'), { ...order({ userId: 'bob', vehicleId: 'b1' }), createdAt: Timestamp.now() });
  });
});

describe('own data (vehicles, services)', () => {
  test('owner can read and write own vehicle and services', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'users/alice/vehicles/v1')));
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/vehicles/v2'), { make: 'VW', model: 'Polo' }));
    await assertSucceeds(
      setDoc(doc(alice(), 'users/alice/vehicles/v1/services/s1'), { title: 'Olje', odometerKm: 214500 }),
    );
  });

  test("another user's data is denied", async () => {
    await assertFails(getDoc(doc(alice(), 'users/bob/vehicles/b1')));
    await assertFails(setDoc(doc(alice(), 'users/bob/vehicles/x'), { make: 'X' }));
    await assertFails(getDocs(collection(alice(), 'users/bob/vehicles/b1/services')));
  });

  test('signed-out user is denied', async () => {
    await assertFails(getDoc(doc(anon(), 'users/alice/vehicles/v1')));
    await assertFails(getDoc(doc(anon(), 'tasks/t-olje')));
  });
});

describe('catalog and market listings', () => {
  test('readable when signed in', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'tasks/t-olje')));
    await assertSucceeds(getDocs(collection(alice(), 'marketListings')));
  });

  test('not writable', async () => {
    for (const path of ['tasks/x', 'parts/x', 'suppliers/x', 'workshops/x', 'marketListings/x']) {
      await assertFails(setDoc(doc(alice(), path), { a: 1 }));
    }
    await assertFails(updateDoc(doc(alice(), 'marketListings/m1'), { priceEur: 1 }));
  });
});

describe('orders', () => {
  test('user can place an order with status placed for own vehicle', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'orders/o1'), order()));
  });

  test('order must have status placed', async () => {
    await assertFails(setDoc(doc(alice(), 'orders/o2'), order({ status: 'confirmed' })));
  });

  test('order must belong to the user and have items', async () => {
    await assertFails(setDoc(doc(alice(), 'orders/o3'), order({ userId: 'bob' })));
    await assertFails(setDoc(doc(alice(), 'orders/o4'), order({ items: [] })));
  });

  test("order must reference one of the user's vehicles", async () => {
    await assertFails(setDoc(doc(alice(), 'orders/o5'), order({ vehicleId: 'b1' })));
    const { vehicleId, ...noVehicle } = order();
    await assertFails(setDoc(doc(alice(), 'orders/o6'), noVehicle));
  });

  const seedOrder = (id, overrides = {}) =>
    env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), `orders/${id}`), { ...order(overrides), createdAt: Timestamp.now() }),
    );

  test('user cannot set any other status or delete', async () => {
    await seedOrder('mine');
    await assertFails(updateDoc(doc(alice(), 'orders/mine'), { status: 'delivered' }));
    await assertFails(updateDoc(doc(alice(), 'orders/mine'), { status: 'confirmed' }));
    await assertFails(deleteDoc(doc(alice(), 'orders/mine')));
  });

  test('owner can cancel a placed order (US-12)', async () => {
    await seedOrder('mine');
    await assertSucceeds(updateDoc(doc(alice(), 'orders/mine'), { status: 'cancelled' }));
  });

  test('cancel is denied once confirmed, for other users, or with other fields', async () => {
    await seedOrder('conf', { status: 'confirmed' });
    await assertFails(updateDoc(doc(alice(), 'orders/conf'), { status: 'cancelled' }));
    await seedOrder('mine');
    await assertFails(updateDoc(doc(bob(), 'orders/mine'), { status: 'cancelled' }));
    await assertFails(updateDoc(doc(alice(), 'orders/mine'), { status: 'cancelled', totalEur: 0 }));
  });

  test("reading: own orders with where userId == uid, not other users' orders", async () => {
    await assertSucceeds(getDocs(query(collection(alice(), 'orders'), where('userId', '==', 'alice'))));
    await assertFails(getDocs(collection(alice(), 'orders')));
    await assertFails(getDoc(doc(alice(), 'orders/bobs')));
  });
});

describe('bookings', () => {
  const id = 'w-skupnostna_20270109_1000';

  test('booking a free future slot succeeds', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), `bookings/${id}`), { userId: 'alice', workshopId: 'w-skupnostna', startAt: future() }),
    );
  });

  test('second booking of the same slot is denied', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), `bookings/${id}`), { userId: 'alice', workshopId: 'w-skupnostna', startAt: future() }),
    );
    await assertFails(
      setDoc(doc(bob(), `bookings/${id}`), { userId: 'bob', workshopId: 'w-skupnostna', startAt: future() }),
    );
  });

  test('booking in the past or for another user is denied', async () => {
    await assertFails(
      setDoc(doc(alice(), 'bookings/w_past'), { userId: 'alice', workshopId: 'w', startAt: past() }),
    );
    await assertFails(
      setDoc(doc(alice(), 'bookings/w_other'), { userId: 'bob', workshopId: 'w', startAt: future() }),
    );
  });

  test('id must be a slot of an existing workshop', async () => {
    const b = { userId: 'alice', workshopId: 'w-skupnostna', startAt: future() };
    await assertFails(setDoc(doc(alice(), 'bookings/w-other_20270109_1000'), b));
    await assertFails(setDoc(doc(alice(), 'bookings/w-skupnostna_anything'), b));
    await assertFails(
      setDoc(doc(alice(), 'bookings/w-missing_20270109_1000'), { ...b, workshopId: 'w-missing' }),
    );
  });

  test('only the owner can cancel (delete)', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), `bookings/${id}`), { userId: 'alice', workshopId: 'w-skupnostna', startAt: future() }),
    );
    await assertFails(deleteDoc(doc(bob(), `bookings/${id}`)));
    await assertSucceeds(deleteDoc(doc(alice(), `bookings/${id}`)));
  });
});

describe('workshop ratings (US-14)', () => {
  const rating = (uid, overrides = {}) => ({ userId: uid, workshopId: 'w-skupnostna', stars: 4, ...overrides });

  test('user can rate a workshop and change the rating; others can read it', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_alice'), rating('alice')));
    await assertSucceeds(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_alice'), rating('alice', { stars: 2 })));
    await assertSucceeds(getDocs(collection(bob(), 'workshopRatings')));
    await assertFails(getDocs(collection(anon(), 'workshopRatings')));
  });

  test('stars must be an integer from 1 to 5', async () => {
    for (const stars of [0, 6, 4.5, '5']) {
      await assertFails(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_alice'), rating('alice', { stars })));
    }
  });

  test("cannot rate as someone else, under another id, or a missing workshop", async () => {
    await assertFails(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_bob'), rating('bob')));
    await assertFails(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_bob'), rating('alice')));
    await assertFails(setDoc(doc(alice(), 'workshopRatings/x_alice'), rating('alice', { workshopId: 'x' })));
  });

  test('ratings cannot be deleted by users', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'workshopRatings/w-skupnostna_alice'), rating('alice')));
    await assertFails(deleteDoc(doc(alice(), 'workshopRatings/w-skupnostna_alice')));
  });
});
