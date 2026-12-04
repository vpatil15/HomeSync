# HomeSync Cloud Functions

Server code that runs on Firebase, so the app never holds email passwords.

| Function | When it runs | What it does |
| --- | --- | --- |
| `emailNewInvite` | Someone is invited (a new `members` document with `status: invited`) | Emails the invitation and saves `inviteEmailStatus` (`sent` or `failed`) |
| `resendInvite` | A member taps **Resend invite** (sets `resendRequestedAt`) | Emails the invitation again |

## Push notifications (Firebase Cloud Messaging)

When you log in, the app saves your phone's **FCM token** in your
`users/{uid}` document (`fcmTokens`); logging out removes it. These
functions then send notifications whenever the household's data changes.
They run on Google's servers, so nobody can fake a notification from the
app. The person who made the change is never notified about it, and each
person's **Settings** switches are respected.

| Function | When it runs | Who is notified | Settings switch |
| --- | --- | --- | --- |
| `notifyNewMessage` | New Bulletin Board message | Everyone else | (always) |
| `notifyNewChore` | New task | The people doing it | Chore reminders |
| `notifyChoreChanged` | Task marked done / approved | The approver / the people who did it | Chore reminders |
| `notifyNewBill` | New bill | The people sharing it | Bill reminders |
| `notifyNewExpense` | New expense | The people sharing it | Bill reminders |
| `notifyNewShoppingItem` | New shopping list item | Everyone else | Shopping list updates |

Phones that deleted the app are removed from `fcmTokens` automatically.
These functions live in their own folder, `backend/notifications/`
(`index.js` for the triggers, `notify_core.js` for who gets what, tested by
`notify_core.test.js`), so they can be deployed without the invite-email
secrets. They run in **us-west1**, the same region as the Firestore
database. Deploy them from the `backend` folder:

```bash
cd notifications && npm install && cd ..
firebase deploy --only functions:notifications --project homesync-g7
```

**Phones:**

- **Android** works on phones and on emulators with Google Play.
- **iPhone** needs a **paid Apple Developer account**: add the **Push
  Notifications** capability to the Runner target in Xcode, create an
  **APNs key** on the Apple Developer site, and upload it in the Firebase
  console > Project settings > **Cloud Messaging**. Without it the iPhone
  app works normally but doesn't receive push notifications.

## Nearby store search (Google Places API)

`searchNearbyStores` is a callable function the Shopping List map uses to
find grocery stores near the user. It lives in `backend/places/`
(`index.js` for the function, `places_core.js` for the search, tested by
`places_core.test.js`) and runs in **us-west1**.

It calls **Places API (New)** Nearby Search with the `HomeSyncPlaces` API
key. The key is kept in Secret Manager, never in the app. Set it once,
then deploy from the `backend` folder:

```bash
firebase functions:secrets:set GOOGLE_PLACES_API_KEY --project homesync-g7
cd places && npm install && cd ..
firebase deploy --only functions:places --project homesync-g7
```

**Keeping it free:** Google gives 5,000 Nearby Search (Pro) requests a
month at no cost. The function asks only for Pro-tier fields (name,
address, location and type), and both the app and the function reuse a
search for 10 minutes for points within about 100 m. To make sure the
bill can never go over, set a daily limit in the Google Cloud console:
APIs & Services > Places API (New) > Quotas, for example 150 requests a
day.

The invited person installs or opens HomeSync, signs up (or logs in) with the
invited email address, and taps **Accept**. They then have full access to the
household.

## One-time setup

1. **Upgrade the Firebase project to the Blaze plan** (Firebase console >
   Upgrade). Cloud Functions need it. Normal use stays within the free
   monthly allowance; add a budget alert (for example $1) in Google Cloud
   Billing to be safe.
2. **Create the sending Gmail account** (for example a new
   `homesync.invites@gmail.com`), turn on 2-Step Verification, then create an
   **App password** at <https://myaccount.google.com/apppasswords>.
3. From the `backend` folder, save the app password as a secret:

   ```bash
   firebase functions:secrets:set GMAIL_APP_PASSWORD --project homesync-g7
   ```

4. Deploy the functions and the rules. The first deploy asks for
   `INVITE_FROM_EMAIL` (the Gmail address from step 2) and
   `APP_DOWNLOAD_URL` (a link to get the app; press Enter to leave it empty):

   ```bash
   cd functions && npm install && cd ..
   firebase deploy --only functions,firestore --project homesync-g7
   ```

Gmail allows about 500 emails a day, which is plenty for this app.

## Testing locally (free, no Blaze needed)

```bash
cd functions && npm test
```

To run the functions in the emulator, create `functions/.env.local` with
`INVITE_FROM_EMAIL=you@example.com` and `functions/.secret.local` with
`GMAIL_APP_PASSWORD=` (empty). With no password, the emulator prints each
email in the log instead of sending it. Both files are ignored by git.

```bash
firebase emulators:start --only firestore,functions --project demo-homesync
```
