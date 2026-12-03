// HomeSync store search. Deploy with:
//   cd places && npm install && cd ..
//   firebase deploy --only functions:places --project homesync-g7
//
// The Places API key is a secret, set once with:
//   firebase functions:secrets:set GOOGLE_PLACES_API_KEY --project homesync-g7

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');

const { searchNearby, SearchError } = require('./places_core');

const GOOGLE_PLACES_API_KEY = defineSecret('GOOGLE_PLACES_API_KEY');

// Recent answers, so people opening the map again nearby don't cost
// another Places search. Points are rounded to about 100 m.
const CACHE_MS = 10 * 60 * 1000;
const cache = new Map();

function cacheKey({ latitude, longitude, radius }) {
  return `${latitude.toFixed(3)},${longitude.toFixed(3)},${radius || ''}`;
}

exports.searchNearbyStores = onCall(
  {
    region: 'us-west1',
    secrets: [GOOGLE_PLACES_API_KEY],
    // A cap on running copies, as a guard against runaway costs.
    maxInstances: 3,
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Log in to search for stores.');
    }
    const data = request.data || {};
    try {
      const key =
        typeof data.latitude === 'number' && typeof data.longitude === 'number'
          ? cacheKey(data)
          : null;
      const hit = key && cache.get(key);
      if (hit && Date.now() - hit.at < CACHE_MS) return { stores: hit.stores };

      const stores = await searchNearby(data, {
        apiKey: GOOGLE_PLACES_API_KEY.value(),
        logger,
      });
      if (key) cache.set(key, { at: Date.now(), stores });
      if (cache.size > 200) cache.delete(cache.keys().next().value);
      return { stores };
    } catch (error) {
      if (error instanceof SearchError) {
        throw new HttpsError(error.code, error.message, error.details);
      }
      logger.error('Store search failed', { error: String(error) });
      throw new HttpsError('internal', 'Could not find nearby stores.');
    }
  },
);
