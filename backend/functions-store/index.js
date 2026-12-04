const { defineSecret } = require('firebase-functions/params');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const logger = require('firebase-functions/logger');

const GOOGLE_PLACES_API_KEY = defineSecret('GOOGLE_PLACES_API_KEY');

exports.searchNearbyStores = onCall(
  {
    secrets: [GOOGLE_PLACES_API_KEY],
    enforceAppCheck: false,
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        'unauthenticated',
        'You must be signed in to search for stores.',
      );
    }

    const { latitude, longitude, radius = 5000 } = request.data || {};

    if (
      typeof latitude !== 'number' ||
      typeof longitude !== 'number' ||
      !Number.isFinite(latitude) ||
      !Number.isFinite(longitude) ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180
    ) {
      throw new HttpsError(
        'invalid-argument',
        'Valid latitude and longitude are required.',
      );
    }

    const searchRadius = Math.min(
      Math.max(Number(radius) || 5000, 100),
      50000,
    );

    try {
      const response = await fetch(
        'https://places.googleapis.com/v1/places:searchNearby',
        {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': GOOGLE_PLACES_API_KEY.value(),
            'X-Goog-FieldMask': [
              'places.id',
              'places.displayName',
              'places.formattedAddress',
              'places.location',
            ].join(','),
          },
          body: JSON.stringify({
            includedTypes: [
              'supermarket',
              'grocery_store',
              'convenience_store',
            ],
            maxResultCount: 20,
            rankPreference: 'DISTANCE',
            locationRestriction: {
              circle: {
                center: { latitude, longitude },
                radius: searchRadius,
              },
            },
          }),
        },
      );

      if (!response.ok) {
        const errorText = await response.text();
        logger.error('Google Places API error', {
          status: response.status,
          error: errorText,
        });

        throw new HttpsError(
          'internal',
          'Could not retrieve nearby stores.',
        );
      }

      const data = await response.json();

      return {
        stores: (data.places || []).map((place) => ({
          id: place.id,
          placeId: place.id,
          name: place.displayName?.text || 'Unknown Store',
          address: place.formattedAddress || '',
          latitude: place.location?.latitude ?? 0,
          longitude: place.location?.longitude ?? 0,
        })),
      };
    } catch (error) {
      if (error instanceof HttpsError) throw error;

      logger.error('Nearby store search failed', {
        error: String(error),
      });

      throw new HttpsError(
        'internal',
        'Something went wrong searching for nearby stores.',
      );
    }
  },
);
