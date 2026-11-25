/**
 * HomeSync invitation emails, sent for free from a Gmail account with
 * Google Apps Script. Setup steps are in README.md next to this file.
 *
 * The app sends: { idToken, householdId, memberId }
 * This script then:
 *   1. checks the Firebase ID token, so only logged-in people can use it,
 *   2. reads the invitation from Firestore *as that person*, so the
 *      Firestore rules decide whether they may see it (only household
 *      members can),
 *   3. emails the invited person, at most once a minute per invitation.
 *
 * Script properties (Project Settings > Script properties):
 *   FIREBASE_API_KEY     the Web API key from Firebase project settings
 *   FIREBASE_PROJECT_ID  homesync-g7
 *   APP_DOWNLOAD_URL     optional link to get the app
 */

var APP_COLOR = '#00695C';
var RESEND_WAIT_SECONDS = 60;
var MAX_EMAILS_PER_PERSON_PER_HOUR = 20;

function doPost(e) {
  try {
    var request = JSON.parse(e.postData.contents);
    if (!request.idToken || !request.householdId || !request.memberId) {
      throw new InviteError('Missing information in the request.');
    }
    var settings = getSettings_();
    var caller = verifyCaller_(request.idToken, settings);
    var member = readMember_(request, settings);
    if (member.status !== 'invited') {
      throw new InviteError('This person has already joined.');
    }
    checkLimits_(caller.localId, request.householdId + '/' + request.memberId);

    var email = buildInviteEmail({
      email: member.email,
      name: member.name,
      invitedByName: member.invitedByName,
      householdName: member.householdName,
      appUrl: settings.appUrl,
    });
    MailApp.sendEmail({
      to: member.email,
      subject: email.subject,
      body: email.text,
      htmlBody: email.html,
      name: 'HomeSync',
    });
    return reply_({ ok: true });
  } catch (error) {
    var message = error instanceof InviteError
      ? error.message
      : 'The email could not be sent. Please try again.';
    if (!(error instanceof InviteError)) console.error(error);
    return reply_({ ok: false, error: message });
  }
}

/** A problem we can explain to the person in the app. */
function InviteError(message) {
  this.message = message;
}

function getSettings_() {
  var props = PropertiesService.getScriptProperties();
  var apiKey = props.getProperty('FIREBASE_API_KEY');
  var projectId = props.getProperty('FIREBASE_PROJECT_ID');
  if (!apiKey || !projectId) {
    throw new Error('Script properties FIREBASE_API_KEY and FIREBASE_PROJECT_ID are not set.');
  }
  return {
    apiKey: apiKey,
    projectId: projectId,
    appUrl: props.getProperty('APP_DOWNLOAD_URL') || '',
  };
}

/** Asks Firebase Auth who the ID token belongs to. Fails if it is fake or expired. */
function verifyCaller_(idToken, settings) {
  var response = UrlFetchApp.fetch(
    'https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=' + settings.apiKey,
    {
      method: 'post',
      contentType: 'application/json',
      payload: JSON.stringify({ idToken: idToken }),
      muteHttpExceptions: true,
    }
  );
  var users = response.getResponseCode() === 200
    ? JSON.parse(response.getContentText()).users
    : null;
  if (!users || !users.length) {
    throw new InviteError('Please log in again, then try once more.');
  }
  return users[0];
}

/** Reads the invitation with the person's own login, so Firestore rules apply. */
function readMember_(request, settings) {
  var url = 'https://firestore.googleapis.com/v1/projects/' + settings.projectId +
    '/databases/(default)/documents/households/' + encodeURIComponent(request.householdId) +
    '/members/' + encodeURIComponent(request.memberId);
  var response = UrlFetchApp.fetch(url, {
    headers: { Authorization: 'Bearer ' + request.idToken },
    muteHttpExceptions: true,
  });
  var code = response.getResponseCode();
  if (code === 404) throw new InviteError('This invitation no longer exists.');
  if (code !== 200) throw new InviteError('You can only send invites for your own household.');

  var fields = JSON.parse(response.getContentText()).fields || {};
  function text(name) {
    return fields[name] && fields[name].stringValue ? fields[name].stringValue : '';
  }
  return {
    email: text('email'),
    name: text('name'),
    status: text('status'),
    invitedByName: text('invitedByName'),
    householdName: text('householdName'),
  };
}

/** Stops the script from being used to send lots of emails. */
function checkLimits_(callerId, inviteKey) {
  var cache = CacheService.getScriptCache();
  if (cache.get('invite:' + inviteKey)) {
    throw new InviteError('An email was just sent. Please wait a minute before sending again.');
  }
  var countKey = 'caller:' + callerId;
  var count = Number(cache.get(countKey) || 0);
  if (count >= MAX_EMAILS_PER_PERSON_PER_HOUR) {
    throw new InviteError('Too many invites sent. Please try again later.');
  }
  cache.put('invite:' + inviteKey, '1', RESEND_WAIT_SECONDS);
  cache.put(countKey, String(count + 1), 3600);
}

function reply_(body) {
  return ContentService.createTextOutput(JSON.stringify(body))
    .setMimeType(ContentService.MimeType.JSON);
}

// ---------- The email ----------
// Same wording and look as backend/functions/invite_email.js.

function escapeHtml_(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function buildInviteEmail(invite) {
  var inviter = invite.invitedByName || 'Someone';
  var household = invite.householdName || 'their household';
  var greeting = invite.name ? 'Hi ' + invite.name + ',' : 'Hi,';
  var subject = inviter + ' invited you to join ' + household + ' on HomeSync';

  var steps = [
    invite.appUrl ? 'Install HomeSync: ' + invite.appUrl : 'Open the HomeSync app on your phone.',
    'Sign up, or log in, with this email address: ' + invite.email,
    'Tap "Accept" on the invitation to ' + household + '.',
  ];

  var text = [
    greeting,
    '',
    inviter + ' invited you to join "' + household + '" on HomeSync, the app for ' +
      'sharing chores, bills, shopping lists and messages with the people you live with.',
    '',
    'To join:',
  ].concat(steps.map(function (step, i) { return (i + 1) + '. ' + step; })).concat([
    '',
    'Once you accept, you can see and use everything in the household.',
    '',
    "If you weren't expecting this, you can ignore this email.",
    '',
    'The HomeSync team',
  ]).join('\n');

  var e = escapeHtml_;
  var button = invite.appUrl
    ? '<p style="margin:24px 0"><a href="' + e(invite.appUrl) + '" style="background:' + APP_COLOR +
      ';color:#ffffff;text-decoration:none;padding:12px 24px;border-radius:24px;font-weight:600;display:inline-block">Get HomeSync</a></p>'
    : '';

  var html =
    '<!doctype html><html><body style="margin:0;padding:0;background:#f4f8f7;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#1b1b1b">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="padding:24px 12px"><tr><td align="center">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;background:#ffffff;border-radius:16px;padding:32px"><tr><td>' +
    '<p style="margin:0 0 4px;font-size:22px;font-weight:700;color:' + APP_COLOR + '">HomeSync</p>' +
    '<h1 style="margin:16px 0;font-size:20px;line-height:1.4">' + e(inviter) +
    ' invited you to join <span style="color:' + APP_COLOR + '">' + e(household) + '</span></h1>' +
    '<p style="margin:0 0 16px;line-height:1.5">' + e(greeting) + '</p>' +
    '<p style="margin:0 0 16px;line-height:1.5">HomeSync is the app for sharing chores, bills, shopping lists and messages with the people you live with.</p>' +
    '<p style="margin:0 0 8px;font-weight:600">To join:</p>' +
    '<ol style="margin:0 0 16px;padding-left:20px;line-height:1.6">' +
    steps.map(function (step) { return '<li>' + e(step) + '</li>'; }).join('') +
    '</ol>' + button +
    '<p style="margin:0 0 16px;line-height:1.5">Once you accept, you can see and use everything in the household.</p>' +
    '<p style="margin:24px 0 0;font-size:13px;color:#5f6b69">If you weren\'t expecting this, you can ignore this email.</p>' +
    '</td></tr></table></td></tr></table></body></html>';

  return { subject: subject, text: text, html: html };
}
