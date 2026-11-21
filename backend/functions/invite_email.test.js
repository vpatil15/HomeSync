const test = require('node:test');
const assert = require('node:assert');

const { buildInviteEmail } = require('./invite_email');

test('the invitation names the inviter, household and email to use', () => {
  const email = buildInviteEmail({
    email: 'sam@gmail.com',
    name: 'Sam',
    invitedByName: 'Vaishnavi Patil',
    householdName: "Vaishnavi's Home",
  });
  assert.strictEqual(email.subject, "Vaishnavi Patil invited you to join Vaishnavi's Home on HomeSync");
  assert.match(email.text, /^Hi Sam,/);
  assert.match(email.text, /log in, with this email address: sam@gmail\.com/);
  assert.match(email.html, /Vaishnavi&#39;s Home/);
  assert.doesNotMatch(email.html, /Get HomeSync/);
});

test('names typed by people cannot inject HTML', () => {
  const email = buildInviteEmail({
    email: 'a@b.com',
    name: '<script>x</script>',
    invitedByName: 'Eve',
    householdName: '<b>Home</b>',
  });
  assert.doesNotMatch(email.html, /<script>|<b>Home/);
  assert.match(email.html, /&lt;b&gt;Home&lt;\/b&gt;/);
});

test('shows a download button when there is an app link', () => {
  const email = buildInviteEmail({
    email: 'a@b.com',
    name: '',
    invitedByName: 'Al',
    householdName: 'Flat',
    appUrl: 'https://example.com/app',
  });
  assert.match(email.html, /href="https:\/\/example\.com\/app"[^>]*>Get HomeSync/);
  assert.match(email.text, /^Hi,/);
  assert.match(email.text, /Install HomeSync: https:\/\/example\.com\/app/);
});
