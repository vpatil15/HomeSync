// Checks who gets each push notification, with a pretend Firestore and FCM.
// Run with:  cd backend/functions && npm test
const test = require('node:test');
const assert = require('node:assert');

const { notifyMembers, build, money } = require('./notify_core');

/**
 * Test Home: Ada (u1) and Sam (u2) have joined; Priya is only invited.
 * Sam has two phones; his old one no longer has the app.
 */
function fakeFirebase({ samSettings = {} } = {}) {
  const docs = {
    'households/h1': { name: 'Test Home' },
    'households/h1/members/ada@example.com': { email: 'ada@example.com', name: 'Ada Lovelace', uid: 'u1', status: 'active' },
    'households/h1/members/sam@example.com': { email: 'sam@example.com', name: 'Sam Lee', uid: 'u2', status: 'active' },
    'households/h1/members/priya@example.com': { email: 'priya@example.com', name: 'Priya', status: 'invited' },
    'users/u1': { fcmTokens: ['ada-phone'] },
    'users/u2': { fcmTokens: ['sam-phone', 'sam-old-phone'], notifications: samSettings },
  };
  const removed = [];
  const snapshot = (path) => ({ data: () => docs[path] });
  const query = (prefix, filters = [], max = Infinity) => ({
    where: (field, _op, value) => query(prefix, [...filters, [field, value]], max),
    limit: (n) => query(prefix, filters, n),
    get: async () => ({
      docs: Object.keys(docs)
        .filter((p) => p.startsWith(prefix + '/') && !p.slice(prefix.length + 1).includes('/'))
        .filter((p) => filters.every(([f, v]) => docs[p][f] === v))
        .slice(0, max)
        .map(snapshot),
    }),
  });
  const db = {
    collection: (path) => query(path),
    doc: (path) => ({
      get: async () => snapshot(path),
      update: async (change) => removed.push({ path, change }),
    }),
  };
  const pushes = [];
  const messaging = {
    sendEachForMulticast: async (message) => {
      pushes.push(message);
      const responses = message.tokens.map((t) =>
        t === 'sam-old-phone'
          ? { success: false, error: { code: 'messaging/registration-token-not-registered' } }
          : { success: true });
      return { successCount: responses.filter((r) => r.success).length, responses };
    },
  };
  return { db, messaging, pushes, removed };
}

const send = (fb, options) =>
  notifyMembers({ householdId: 'h1', actorUid: 'u1', to: null, kind: 'message', title: 'T', body: 'B', ...options },
    { db: fb.db, messaging: fb.messaging });

test('notifies everyone else who has joined, but not the sender', async () => {
  const fb = fakeFirebase();
  assert.strictEqual(await send(fb), 1);
  assert.strictEqual(fb.pushes.length, 1);
  assert.deepStrictEqual(fb.pushes[0].tokens, ['sam-phone', 'sam-old-phone']);
  assert.strictEqual(fb.pushes[0].android.notification.channelId, 'household');
});

test('forgets phones that deleted the app', async () => {
  const fb = fakeFirebase();
  await send(fb);
  assert.strictEqual(fb.removed.length, 1);
  assert.strictEqual(fb.removed[0].path, 'users/u2');
});

test('only notifies the people named in "to"', async () => {
  const fb = fakeFirebase();
  assert.strictEqual(await send(fb, { to: ['priya@example.com'] }), 0);
  assert.strictEqual(fb.pushes.length, 0);
});

test('respects the Settings switches', async () => {
  const fb = fakeFirebase({ samSettings: { shoppingUpdates: false } });
  assert.strictEqual(await send(fb, { kind: 'shopping' }), 0);
  assert.strictEqual(await send(fb, { kind: 'chore' }), 1);
});

test('message notifications show the author, household and text', async () => {
  const { db } = fakeFirebase();
  const n = await build.message({ db, householdId: 'h1', after: { authorName: 'Ada', text: 'Dinner at 7?' } });
  assert.deepStrictEqual(n, { kind: 'message', to: null, title: 'Ada · Test Home', body: 'Dinner at 7?' });
  const photo = await build.message({ db, householdId: 'h1', after: { authorName: 'Ada', text: '' } });
  assert.strictEqual(photo.body, '📷 Photo');
});

test('a new task goes to the people doing it', async () => {
  const { db } = fakeFirebase();
  const n = await build.newChore({
    db, householdId: 'h1', actorUid: 'u1',
    after: { title: 'Dishes', collaboratorIds: ['ada@example.com', 'sam@example.com'] },
  });
  assert.deepStrictEqual(n.to, ['ada@example.com', 'sam@example.com']);
  assert.strictEqual(n.body, 'Ada added you to this task.');
});

test('marking a task done asks the approver; approving tells the doers', async () => {
  const { db } = fakeFirebase();
  const chore = { title: 'Vacuum', approverId: 'ada@example.com', collaboratorIds: ['sam@example.com'] };

  const done = await build.choreChanged({
    db, householdId: 'h1',
    before: { ...chore, status: 'open' },
    after: { ...chore, status: 'awaitingApproval', markedDoneById: 'sam@example.com' },
  });
  assert.deepStrictEqual(done.to, ['ada@example.com']);
  assert.strictEqual(done.title, 'Approve: Vacuum');
  assert.match(done.body, /^Sam marked it as completed/);

  const approved = await build.choreChanged({
    db, householdId: 'h1',
    before: { ...chore, status: 'awaitingApproval' },
    after: { ...chore, status: 'completed' },
  });
  assert.deepStrictEqual(approved.to, ['sam@example.com']);
  assert.strictEqual(approved.body, 'Ada approved your task. Nice work!');

  const renamed = await build.choreChanged({
    db, householdId: 'h1', before: { ...chore, status: 'open' }, after: { ...chore, status: 'open' },
  });
  assert.strictEqual(renamed, null);
});

test('bills and expenses go to the people sharing them', async () => {
  const { db } = fakeFirebase();
  const bill = await build.newBill({
    db, householdId: 'h1', actorUid: 'u1',
    after: { name: 'Rent', amountCents: 120000, splitBetweenIds: ['ada@example.com', 'sam@example.com'] },
  });
  assert.strictEqual(bill.body, 'Ada added $1,200.00, shared with you.');
  assert.deepStrictEqual(bill.to, ['ada@example.com', 'sam@example.com']);

  const expense = await build.newExpense({
    db, householdId: 'h1',
    after: { title: 'Groceries', amountCents: 4250, paidById: 'sam@example.com', shares: { 'ada@example.com': 2125, 'sam@example.com': 2125 } },
  });
  assert.strictEqual(expense.body, 'Sam paid $42.50. Open Finances to see your share.');
  assert.deepStrictEqual(expense.to, ['ada@example.com', 'sam@example.com']);
});

test('shopping items name who added what', async () => {
  const { db } = fakeFirebase();
  const n = await build.newShoppingItem({ db, householdId: 'h1', actorUid: 'u2', after: { name: 'Milk' } });
  assert.deepStrictEqual(n, { kind: 'shopping', to: null, title: 'Shopping list', body: 'Sam added Milk' });
});

test('money is shown in dollars', () => {
  assert.strictEqual(money(5), '$0.05');
  assert.strictEqual(money(123456), '$1,234.56');
});
