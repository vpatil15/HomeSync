// HomeSync Cloud Functions. Deploy with:
//   firebase deploy --only functions --project homesync-g7
// (Cloud Functions need the Firebase Blaze plan.)

const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { defineSecret, defineString } = require('firebase-functions/params');

const logger = require('firebase-functions/logger');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const nodemailer = require('nodemailer');

const { buildInviteEmail } = require('./invite_email');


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

