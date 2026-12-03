// Nearby store search with Google Places API (New). Kept apart from the
// Cloud Function itself so it can be tested without Firebase.

const SEARCH_URL = 'https://places.googleapis.com/v1/places:searchNearby';

// Only these fields are requested. Google bills Nearby Search by the most
// expensive field asked for, and these all stay in the cheaper "Pro" tier
// (5,000 free searches a month). Adding fields like ratings or opening
// hours would move every search to a more expensive tier.
const FIELD_MASK = [
  'places.id',
  'places.displayName',
  'places.formattedAddress',
  'places.location',
  'places.primaryType',
].join(',');

const STORE_TYPES = ['supermarket', 'grocery_store'];
// Google also tags some shops that mainly sell other things as grocery
// stores; leave out the ones that aren't useful for a weekly shop.
const EXCLUDED_TYPES = ['liquor_store', 'convenience_store', 'gas_station'];
const DEFAULT_RADIUS = 5000; // metres
const MAX_RESULTS = 20;

class SearchError extends Error {
  constructor(code, message, details) {
    super(message);
    this.code = code;
    this.details = details;
  }
}

/** Checks the request from the app and fills in defaults. */
function parseRequest(data) {
  const { latitude, longitude, radius } = data || {};
  const valid = (n, limit) =>
    typeof n === 'number' && Number.isFinite(n) && Math.abs(n) <= limit;
  if (!valid(latitude, 90) || !valid(longitude, 180)) {
    throw new SearchError(
      'invalid-argument',
      'Valid latitude and longitude are required.',
    );
  }
  const r = Number(radius) || DEFAULT_RADIUS;
  return {
    latitude,
    longitude,
    radius: Math.min(Math.max(r, 500), 20000),
  };
}

/** Straight-line distance between two points, in metres. */
function distanceMeters(lat1, lng1, lat2, lng2) {
  const toRad = (d) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return Math.round(6371000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
}

/** The body sent to Google. */
function buildBody({ latitude, longitude, radius }) {
  return {
    includedTypes: STORE_TYPES,
    excludedPrimaryTypes: EXCLUDED_TYPES,
    maxResultCount: MAX_RESULTS,
    rankPreference: 'DISTANCE',
    locationRestriction: {
      circle: { center: { latitude, longitude }, radius },
    },
  };
}

/** Turns Google's answer into the stores the app shows, nearest first. */
function toStores(places, { latitude, longitude }) {
  return (places || [])
    .filter((p) => p.id && p.location)
    .filter((p) => !EXCLUDED_TYPES.includes(p.primaryType))
    .map((p) => ({
      placeId: p.id,
      name: p.displayName?.text || 'Store',
      address: p.formattedAddress || '',
      latitude: p.location.latitude,
      longitude: p.location.longitude,
      type: p.primaryType || '',
      distanceMeters: distanceMeters(
        latitude, longitude, p.location.latitude, p.location.longitude),
    }))
    .sort((a, b) => a.distanceMeters - b.distanceMeters);
}

/**
 * Finds grocery stores near the given point.
 * [fetchFn] is passed in so tests can fake Google's answer.
 */
async function searchNearby(data, { apiKey, fetchFn = fetch, logger = console }) {
  const request = parseRequest(data);
  const response = await fetchFn(SEARCH_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key': apiKey,
      'X-Goog-FieldMask': FIELD_MASK,
    },
    body: JSON.stringify(buildBody(request)),
  });
  if (!response.ok) {
    const text = await response.text();
    logger.error('Places API error', { status: response.status, error: text });
    // Google's status and reason (never the key) help explain a failure.
    let reason = '';
    try {
      const err = JSON.parse(text).error || {};
      const info = (err.details || []).find((d) => d.reason) || {};
      reason = [err.status, info.reason].filter(Boolean).join(' ');
    } catch (_) {
      // Not JSON; the status code is enough.
    }
    throw new SearchError('unavailable', 'Could not find nearby stores.', {
      googleStatus: response.status,
      reason,
    });
  }
  const json = await response.json();
  return toStores(json.places, request);
}

module.exports = {
  SEARCH_URL,
  FIELD_MASK,
  SearchError,
  parseRequest,
  distanceMeters,
  buildBody,
  toStores,
  searchNearby,
};
