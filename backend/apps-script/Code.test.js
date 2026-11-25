// Runs Code.gs with pretend Google services, so it can be checked without
// deploying it. Run with:  node --test backend/apps-script
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const source = fs.readFileSync(path.join(__dirname, 'Code.gs'), 'utf8');

/** Loads Code.gs with fake Google services and returns what it did. */
function load({ tokenValid = true, memberStatus = 200, member = {} } = {}) {
  const sent = [];
  const cache = new Map();
  const fetches = [];
  const fields = {
    email: 'sam@gmail.com', name: 'Sam', status: 'invited',
    invitedByName: 'Vaishnavi Patil', householdName: "Vaishnavi's Home", ...member,
  };
  const response = (code, body) => ({
    getResponseCode: () => code,
    getContentText: () => JSON.stringify(body),
  });
  const context = {
    console,
    PropertiesService: {
      getScriptProperties: () => ({
        getProperty: (key) => ({ FIREBASE_API_KEY: 'key', FIREBASE_PROJECT_ID: 'homesync-g7' })[key] || null,
      }),
    },
    UrlFetchApp: {
      fetch: (url, options) => {
        fetches.push({ url, options });
        if (url.includes('accounts:lookup')) {
          return tokenValid ? response(200, { users: [{ localId: 'u1' }] }) : response(400, {});
        }
        return response(memberStatus, {
          fields: Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, { stringValue: v }])),
        });
      },
    },
    CacheService: {
      getScriptCache: () => ({ get: (k) => cache.get(k) ?? null, put: (k, v) => cache.set(k, v) }),
    },
    MailApp: { sendEmail: (mail) => sent.push(mail) },
    ContentService: {
      MimeType: { JSON: 'json' },
      createTextOutput: (text) => ({ setMimeType: () => JSON.parse(text) }),
    },
  };
  vm.createContext(context);
  vm.runInContext(source, context);
  const post = (body) => context.doPost({ postData: { contents: JSON.stringify(body) } });
  return { post, sent, fetches };
}

const request = { idToken: 'token', householdId: 'h1', memberId: 'sam@gmail.com' };

test('emails the invited person after checking the login', () => {
  const app = load();
  assert.deepStrictEqual(app.post(request), { ok: true });
  assert.strictEqual(app.sent.length, 1);
  assert.strictEqual(app.sent[0].to, 'sam@gmail.com');
  assert.strictEqual(app.sent[0].subject, "Vaishnavi Patil invited you to join Vaishnavi's Home on HomeSync");
  // Firestore is read with the person's own login, so the rules apply.
  const read = app.fetches.find((f) => f.url.includes('firestore'));
  assert.match(read.url, /households\/h1\/members\/sam%40gmail\.com$/);
  assert.strictEqual(read.options.headers.Authorization, 'Bearer token');
});

test('refuses a fake or expired login', () => {
  const app = load({ tokenValid: false });
  assert.deepStrictEqual(app.post(request), { ok: false, error: 'Please log in again, then try once more.' });
  assert.strictEqual(app.sent.length, 0);
});

test('refuses people outside the household', () => {
  const app = load({ memberStatus: 403 });
  assert.strictEqual(app.post(request).ok, false);
  assert.strictEqual(app.sent.length, 0);
});

test('does not email someone who already joined', () => {
  const app = load({ member: { status: 'active' } });
  assert.deepStrictEqual(app.post(request), { ok: false, error: 'This person has already joined.' });
});

test('waits a minute before sending the same invite again', () => {
  const app = load();
  assert.strictEqual(app.post(request).ok, true);
  assert.match(app.post(request).error, /wait a minute/);
  assert.strictEqual(app.sent.length, 1);
});

test('names cannot inject HTML into the email', () => {
  const app = load({ member: { householdName: '<b>Home</b>' } });
  app.post(request);
  assert.doesNotMatch(app.sent[0].htmlBody, /<b>Home/);
  assert.match(app.sent[0].htmlBody, /&lt;b&gt;Home/);
});
