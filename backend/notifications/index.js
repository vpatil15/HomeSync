// HomeSync push notifications with Firebase Cloud Messaging (FCM).
// Deploy with:  firebase deploy --only functions:notifications --project homesync-g7
//
// Each function runs on Google's servers when something changes in
// Firestore, works out who in the household should hear about it, and sends
// a notification to each of their phones. The app only saves each phone's
// FCM token (users/{uid}.fcmTokens); it never sends notifications itself, so
// nobody can fake one.
//
// | Change in Firestore          | Who is notified          | Settings switch       |
// | ---------------------------- | ------------------------ | --------------------- |
// | New Bulletin Board message   | Everyone else            | (always)              |
// | New task                     | The people doing it      | Chore reminders       |
// | Task marked done             | The approver             | Chore reminders       |
// | Task approved                | The people who did it    | Chore reminders       |
// | New bill                     | The people sharing it    | Bill reminders        |
// | New expense                  | The people sharing it    | Bill reminders        |
// | New shopping list item       | Everyone else            | Shopping list updates |
//
// The person who made the change is never notified about it.

const {
  onDocumentCreatedWithAuthContext,
  onDocumentUpdatedWithAuthContext,
} = require('firebase-functions/v2/firestore');
const logger = require('firebase-functions/logger');
const { getFirestore } = require('firebase-admin/firestore');

const { initializeApp } = require('firebase-admin/app');

const { notifyMembers, build } = require('./notify_core');

initializeApp();

/** Runs a builder for a Firestore change and sends what it returns. */
async function handle(builder, event, { before, after }) {
  if (!after) return;
  const db = getFirestore();
  const householdId = event.params.householdId;
  const actorUid = event.authType === 'app_user' ? event.authId : undefined;
  const notification = await builder({ db, householdId, actorUid, before, after });
  if (!notification) return;
  try {
    await notifyMembers({ householdId, actorUid, ...notification });
  } catch (error) {
    logger.error('Could not send notification', { householdId, error: String(error) });
  }
}

// Firestore triggers must run in the same region as the database.
const REGION = 'us-west1';

const created = (path, builder) =>
  onDocumentCreatedWithAuthContext({ document: path, region: REGION }, (event) =>
    handle(builder, event, { after: event.data?.data() }));

const updated = (path, builder) =>
  onDocumentUpdatedWithAuthContext({ document: path, region: REGION }, (event) =>
    handle(builder, event, {
      before: event.data?.before.data(),
      after: event.data?.after.data(),
    }));

module.exports = {
  notifyNewMessage: created('households/{householdId}/bulletinMessages/{id}', build.message),
  notifyNewChore: created('households/{householdId}/chores/{id}', build.newChore),
  notifyChoreChanged: updated('households/{householdId}/chores/{id}', build.choreChanged),
  notifyNewBill: created('households/{householdId}/bills/{id}', build.newBill),
  notifyNewExpense: created('households/{householdId}/expenses/{id}', build.newExpense),
  notifyNewShoppingItem: created('households/{householdId}/shoppingItems/{id}', build.newShoppingItem),
};
