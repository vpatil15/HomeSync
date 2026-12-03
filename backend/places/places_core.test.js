const test = require('node:test');
const assert = require('node:assert');

const {
  SEARCH_URL,
  FIELD_MASK,
  parseRequest,
  distanceMeters,
  toStores,
  searchNearby,
} = require('./places_core');

const here = { latitude: 37.3496, longitude: -121.9381 };

function fakeFetch(json, { ok = true, status = 200 } = {}) {
  const calls = [];
  const fn = async (url, options) => {
    calls.push({ url, options });
    return { ok, status, json: async () => json, text: async () => 'error' };
  };
  fn.calls = calls;
  return fn;
}

test('rejects a missing or impossible location', () => {
  assert.throws(() => parseRequest({}), { code: 'invalid-argument' });
  assert.throws(() => parseRequest({ latitude: 95, longitude: 0 }), {
    code: 'invalid-argument',
  });
  assert.throws(() => parseRequest({ latitude: '37', longitude: -121 }), {
    code: 'invalid-argument',
  });
});

test('keeps the search radius between 500 m and 20 km', () => {
  assert.strictEqual(parseRequest(here).radius, 5000);
  assert.strictEqual(parseRequest({ ...here, radius: 10 }).radius, 500);
  assert.strictEqual(parseRequest({ ...here, radius: 99999 }).radius, 20000);
});

test('measures distance in metres', () => {
  assert.strictEqual(distanceMeters(0, 0, 0, 0), 0);
  // One degree of latitude is about 111 km.
  const d = distanceMeters(0, 0, 1, 0);
  assert.ok(d > 110000 && d < 112000, String(d));
});

test('turns places into stores, nearest first', () => {
  const stores = toStores(
    [
      {
        id: 'far',
        displayName: { text: 'Far Market' },
        formattedAddress: '2 Far St',
        location: { latitude: 37.36, longitude: -121.9381 },
        primaryType: 'supermarket',
      },
      { id: 'no-location', displayName: { text: 'Broken' } },
      {
        id: 'near',
        displayName: { text: 'Near Grocery' },
        location: { latitude: 37.3497, longitude: -121.9381 },
      },
    ],
    here,
  );
  assert.deepStrictEqual(
    stores.map((s) => s.placeId),
    ['near', 'far'],
  );
  assert.strictEqual(stores[0].name, 'Near Grocery');
  assert.strictEqual(stores[0].address, '');
  assert.ok(stores[0].distanceMeters < 20);
  assert.strictEqual(stores[1].type, 'supermarket');
});

test('asks Google only for the cheaper fields', async () => {
  const fetchFn = fakeFetch({ places: [] });
  const stores = await searchNearby(here, { apiKey: 'test-key', fetchFn });
  assert.deepStrictEqual(stores, []);
  const { url, options } = fetchFn.calls[0];
  assert.strictEqual(url, SEARCH_URL);
  assert.strictEqual(options.headers['X-Goog-Api-Key'], 'test-key');
  assert.strictEqual(options.headers['X-Goog-FieldMask'], FIELD_MASK);
  assert.ok(!FIELD_MASK.includes('rating'));
  assert.ok(!FIELD_MASK.includes('openingHours'));
  const body = JSON.parse(options.body);
  assert.deepStrictEqual(body.includedTypes, ['supermarket', 'grocery_store']);
  assert.deepStrictEqual(body.excludedPrimaryTypes, [
    'liquor_store',
    'convenience_store',
    'gas_station',
  ]);
  assert.strictEqual(body.rankPreference, 'DISTANCE');
});

test('a Google error becomes a friendly error', async () => {
  const fetchFn = fakeFetch({}, { ok: false, status: 403 });
  await assert.rejects(
    searchNearby(here, {
      apiKey: 'k',
      fetchFn,
      logger: { error() {} },
    }),
    { code: 'unavailable' },
  );
});

test('leaves out liquor and convenience stores', () => {
  const stores = toStores(
    [
      { id: 'a', primaryType: 'liquor_store', location: here },
      { id: 'b', primaryType: 'convenience_store', location: here },
      { id: 'c', primaryType: 'supermarket', location: here },
      { id: 'd', location: here },
    ],
    here,
  );
  assert.deepStrictEqual(stores.map((s) => s.placeId), ['c', 'd']);
});
