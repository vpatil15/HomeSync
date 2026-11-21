// Builds the invitation email. Kept separate from index.js so it can be
// tested without Firebase.

const APP_COLOR = '#00695C';

function escapeHtml(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/**
 * @param {object} invite
 * @param {string} invite.email          who is invited (lowercase)
 * @param {string} invite.name           their name, as typed by the inviter
 * @param {string} invite.invitedByName  who sent the invite
 * @param {string} invite.householdName
 * @param {string} [invite.appUrl]       where to get the app, if there is one
 * @returns {{subject: string, text: string, html: string}}
 */
function buildInviteEmail({ email, name, invitedByName, householdName, appUrl }) {
  const inviter = invitedByName || 'Someone';
  const household = householdName || 'their household';
  const greeting = name ? `Hi ${name},` : 'Hi,';
  const subject = `${inviter} invited you to join ${household} on HomeSync`;

  const steps = [
    appUrl
      ? `Install HomeSync: ${appUrl}`
      : 'Open the HomeSync app on your phone.',
    `Sign up, or log in, with this email address: ${email}`,
    `Tap "Accept" on the invitation to ${household}.`,
  ];

  const text = [
    greeting,
    '',
    `${inviter} invited you to join "${household}" on HomeSync, the app for ` +
      'sharing chores, bills, shopping lists and messages with the people ' +
      'you live with.',
    '',
    'To join:',
    ...steps.map((step, i) => `${i + 1}. ${step}`),
    '',
    'Once you accept, you can see and use everything in the household.',
    '',
    "If you weren't expecting this, you can ignore this email.",
    '',
    'The HomeSync team',
  ].join('\n');

  const e = escapeHtml;
  const button = appUrl
    ? `<p style="margin:24px 0"><a href="${e(appUrl)}" style="background:${APP_COLOR};color:#ffffff;text-decoration:none;padding:12px 24px;border-radius:24px;font-weight:600;display:inline-block">Get HomeSync</a></p>`
    : '';

  const html = `<!doctype html>
<html>
  <body style="margin:0;padding:0;background:#f4f8f7;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#1b1b1b">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="padding:24px 12px">
      <tr><td align="center">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;background:#ffffff;border-radius:16px;padding:32px">
          <tr><td>
            <p style="margin:0 0 4px;font-size:22px;font-weight:700;color:${APP_COLOR}">HomeSync</p>
            <h1 style="margin:16px 0;font-size:20px;line-height:1.4">${e(inviter)} invited you to join <span style="color:${APP_COLOR}">${e(household)}</span></h1>
            <p style="margin:0 0 16px;line-height:1.5">${e(greeting)}</p>
            <p style="margin:0 0 16px;line-height:1.5">HomeSync is the app for sharing chores, bills, shopping lists and messages with the people you live with.</p>
            <p style="margin:0 0 8px;font-weight:600">To join:</p>
            <ol style="margin:0 0 16px;padding-left:20px;line-height:1.6">
              ${steps.map((step) => `<li>${e(step)}</li>`).join('\n              ')}
            </ol>
            ${button}
            <p style="margin:0 0 16px;line-height:1.5">Once you accept, you can see and use everything in the household.</p>
            <p style="margin:24px 0 0;font-size:13px;color:#5f6b69">If you weren't expecting this, you can ignore this email.</p>
          </td></tr>
        </table>
      </td></tr>
    </table>
  </body>
</html>`;

  return { subject, text, html };
}

module.exports = { buildInviteEmail };
