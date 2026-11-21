# HomeSync Cloud Functions

Server code that runs on Firebase, so the app never holds email passwords.

| Function | When it runs | What it does |
| --- | --- | --- |
| `emailNewInvite` | Someone is invited (a new `members` document with `status: invited`) | Emails the invitation and saves `inviteEmailStatus` (`sent` or `failed`) |
| `resendInvite` | A member taps **Resend invite** (sets `resendRequestedAt`) | Emails the invitation again |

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
