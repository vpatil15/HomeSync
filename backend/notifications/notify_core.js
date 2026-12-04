// Who gets each push notification, and what it says. Used by
// index.js; kept apart so it can be tested without Firebase.

const logger = require('firebase-functions/logger');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

/** Which Settings switch each kind of notification follows. */
const SETTING_FOR_KIND = {
  message: null,
  chore: 'choreReminders',
  bill: 'billReminders',
  expense: 'billReminders',
  shopping: 'shoppingUpdates',
};

/** Errors that mean a phone no longer has the app. */
const GONE = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

function money(cents) {
  return '$' + (Number(cents || 0) / 100).toLocaleString('en-US', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
}

function shorten(text, max) {
  const s = String(text || '');
  return s.length > max ? s.slice(0, max - 1) + '…' : s;
}

/**
 * Sends one notification to members of a household.
 *
 * @param {object} options
 * @param {string} options.householdId
 * @param {string|undefined} options.actorUid  who made the change (skipped)
 * @param {string[]|null} options.to  member ids (emails), or null for everyone
 * @param {string} options.kind  a key of SETTING_FOR_KIND
 * @param {string} options.title
 * @param {string} options.body
 * @param {object} [deps]  Firestore and Messaging (tests pass fakes)
 * @returns {Promise<number>} how many phones it was sent to
 */
async function notifyMembers(
  { householdId, actorUid, to, kind, title, body },
  { db = getFirestore(), messaging = getMessaging() } = {},
) {
  const members = await db
    .collection(`households/${householdId}/members`)
    .where('status', '==', 'active')
    .get();
  const recipients = members.docs
    .map((doc) => doc.data())
    .filter((m) => m.uid && m.uid !== actorUid && (!to || to.includes(m.email)));

  const setting = SETTING_FOR_KIND[kind];
  let sent = 0;
  for (const member of recipients) {
    const userRef = db.doc(`users/${member.uid}`);
    const user = (await userRef.get()).data() || {};
    if (setting && user.notifications?.[setting] === false) continue;
    const tokens = Array.isArray(user.fcmTokens) ? user.fcmTokens : [];
    if (tokens.length === 0) continue;

    const result = await messaging.sendEachForMulticast({
      tokens,
      notification: { title: shorten(title, 100), body: shorten(body, 300) },
      data: { kind, householdId },
      android: { priority: 'high', notification: { channelId: 'household' } },
      apns: { payload: { aps: { sound: 'default' } } },
    });
    sent += result.successCount;

    // Forget phones that deleted the app.
    const gone = tokens.filter((_, i) => GONE.has(result.responses[i]?.error?.code));
    if (gone.length) {
      await userRef.update({ fcmTokens: FieldValue.arrayRemove(...gone) });
    }
  }
  logger.info('Notification sent', { householdId, kind, phones: sent });
  return sent;
}

/** The name of the member with this id (email), for notification text. */
async function memberName(db, householdId, memberId) {
  if (!memberId) return 'Someone';
  const doc = await db.doc(`households/${householdId}/members/${memberId}`).get();
  const name = doc.data()?.name || 'Someone';
  return name.split(' ')[0];
}

async function householdName(db, householdId) {
  const doc = await db.doc(`households/${householdId}`).get();
  return doc.data()?.name || 'HomeSync';
}

/** The first name of the logged-in person who made a change. */
async function actorName(db, householdId, actorUid) {
  if (!actorUid) return 'Someone';
  const members = await db
    .collection(`households/${householdId}/members`)
    .where('uid', '==', actorUid)
    .limit(1)
    .get();
  const name = members.docs[0]?.data().name || 'Someone';
  return name.split(' ')[0];
}

// ---------- What each change sends ----------
// Each builder takes the change and returns the notification, or null when
// nobody needs to hear about it. They are plain functions so they can be
// tested without Firebase.

const build = {
  async message({ db, householdId, after }) {
    const home = await householdName(db, householdId);
    return {
      kind: 'message',
      to: null,
      title: `${after.authorName || 'Someone'} · ${home}`,
      body: after.text ? after.text : '📷 Photo',
    };
  },

  async newChore({ db, householdId, actorUid, after }) {
    return {
      kind: 'chore',
      to: after.collaboratorIds || [],
      title: `New task: ${after.title}`,
      body: `${await actorName(db, householdId, actorUid)} added you to this task.`,
    };
  },

  async choreChanged({ db, householdId, before, after }) {
    if (before.status !== 'awaitingApproval' && after.status === 'awaitingApproval') {
      const who = await memberName(db, householdId, after.markedDoneById);
      return {
        kind: 'chore',
        to: [after.approverId],
        title: `Approve: ${after.title}`,
        body: `${who} marked it as completed and is waiting for your approval.`,
      };
    }
    if (before.status !== 'completed' && after.status === 'completed') {
      const who = await memberName(db, householdId, after.approverId);
      return {
        kind: 'chore',
        to: after.collaboratorIds || [],
        title: `Approved: ${after.title}`,
        body: `${who} approved your task. Nice work!`,
      };
    }
    return null;
  },

  async newBill({ db, householdId, actorUid, after }) {
    return {
      kind: 'bill',
      to: after.splitBetweenIds || [],
      title: `New bill: ${after.name}`,
      body: `${await actorName(db, householdId, actorUid)} added ` +
        `${money(after.amountCents)}, shared with you.`,
    };
  },

  async newExpense({ db, householdId, after }) {
    const payer = await memberName(db, householdId, after.paidById);
    const shares = after.shares || {};
    return {
      kind: 'expense',
      to: Object.keys(shares),
      title: `New expense: ${after.title}`,
      body: `${payer} paid ${money(after.amountCents)}. ` +
        'Open Finances to see your share.',
    };
  },

  async newShoppingItem({ db, householdId, actorUid, after }) {
    return {
      kind: 'shopping',
      to: null,
      title: 'Shopping list',
      body: `${await actorName(db, householdId, actorUid)} added ${after.name}`,
    };
  },
};

module.exports = { notifyMembers, build, money };
