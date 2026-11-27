// HomeSync Cloud Functions. Deploy with:
//   firebase deploy --only functions --project homesync-g7
// (Cloud Functions need the Firebase Blaze plan.)

const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { defineSecret, defineString } = require('firebase-functions/params');
const GOOGLE_PLACES_API_KEY = defineSecret('GOOGLE_PLACES_API_KEY');
const logger = require('firebase-functions/logger');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const nodemailer = require('nodemailer');

const { buildInviteEmail } = require('./invite_email');

const { onCall, HttpsError } = require('firebase-functions/v2/https');

initializeApp();

// The Gmail account invitations are sent from, and its app password
// (Google Account > Security > App passwords). The password is a secret, so
// it is never stored in the code.
const INVITE_FROM_EMAIL = defineString('INVITE_FROM_EMAIL');
const GMAIL_APP_PASSWORD = defineSecret('GMAIL_APP_PASSWORD');
// Optional link to download the app, shown as a button in the email.
const APP_DOWNLOAD_URL = defineString('APP_DOWNLOAD_URL', { default: '' });

const MEMBER_PATH = 'households/{householdId}/members/{memberId}';

function createTransport() {
  const password = GMAIL_APP_PASSWORD.value();
  // In the local emulator without a password, print the email instead of
  // sending it, so the whole flow can be tested for free.
  if (process.env.FUNCTIONS_EMULATOR === 'true' && !password) {
    return nodemailer.createTransport({ jsonTransport: true });
  }
  return nodemailer.createTransport({
    service: 'gmail',
    auth: { user: INVITE_FROM_EMAIL.value(), pass: password },
  });
}

/** Sends the invitation email and records the result on the member. */
async function sendInvite(ref, member) {
  const email = buildInviteEmail({
    email: member.email,
    name: member.name,
    invitedByName: member.invitedByName,
    householdName: member.householdName,
    appUrl: APP_DOWNLOAD_URL.value(),
  });
  try {
    const info = await createTransport().sendMail({
      from: { name: 'HomeSync', address: INVITE_FROM_EMAIL.value() },
      to: member.email,
      subject: email.subject,
      text: email.text,
      html: email.html,
    });
    if (info.message) logger.info('Invite email (emulator, not sent)', info.message.toString());
    logger.info('Invite email sent', { to: member.email });
    await ref.update({
      inviteEmailStatus: 'sent',
      inviteEmailSentAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    logger.error('Could not send invite email', { to: member.email, error: String(error) });
    await ref.update({ inviteEmailStatus: 'failed' });
  }
}

// Someone was invited: email them.
exports.emailNewInvite = onDocumentCreated(
  { document: MEMBER_PATH, secrets: [GMAIL_APP_PASSWORD] },
  async (event) => {
    const member = event.data?.data();
    if (!member || member.status !== 'invited') return;
    await sendInvite(event.data.ref, member);
  },
);

// A member tapped "Resend invite" in the app, which sets resendRequestedAt.
exports.resendInvite = onDocumentUpdated(
  { document: MEMBER_PATH, secrets: [GMAIL_APP_PASSWORD] },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || after.status !== 'invited') return;
    const requested = after.resendRequestedAt;
    if (!requested || requested.isEqual?.(before.resendRequestedAt)) return;
    await sendInvite(event.data.after.ref, after);
  },
);

// Searches for nearby grocery stores using Google Places API.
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
                center: {
                  latitude,
                  longitude,
                },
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
      if (error instanceof HttpsError) {
        throw error;
      }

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
