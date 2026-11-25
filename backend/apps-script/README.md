# Free invitation emails (Google Apps Script)

HomeSync emails invitations with a small Google Apps Script that sends from a
Gmail account. It is free (about 100 emails a day) and needs no Firebase
upgrade.

How it works:

1. Someone invites a person in the app.
2. The app sends the invitation id and the person's Firebase login to the
   script.
3. The script checks the login with Firebase, reads the invitation from
   Firestore *with that login* (so the Firestore rules decide whether they
   may), and emails the invited person.
4. The app records "email sent" or "email not sent" on the Members screen.

The script refuses fake or expired logins, people outside the household,
people who already joined, and more than one email a minute for the same
invitation.

## Setup (about 5 minutes)

1. Sign in to the Gmail account the emails should come from. You can use
   your own, or make one just for the app (for example
   `homesync.invites@gmail.com`).
2. Open <https://script.google.com>, click **New project**, and name it
   **HomeSync Invites**.
3. Delete the starter code, paste everything from `Code.gs`, and click
   **Save**.
4. Click **Project Settings** (gear icon) > **Script properties** > **Add
   script property**, and add:

   | Property | Value |
   | --- | --- |
   | `FIREBASE_PROJECT_ID` | `homesync-g7` |
   | `FIREBASE_API_KEY` | Firebase console > Project settings > General > **Web API Key** |
   | `APP_DOWNLOAD_URL` | optional link to get the app |

5. Click **Deploy** > **New deployment** > gear icon > **Web app**, then set:
   - **Execute as:** Me
   - **Who has access:** Anyone

   Click **Deploy**, then **Authorize access** and choose your Gmail
   account. Google shows "Google hasn't verified this app" because it is
   your own script: click **Advanced** > **Go to HomeSync Invites** >
   **Allow**.
6. Copy the **Web app URL** (it ends in `/exec`) and paste it into
   `frontend/lib/core/app_config.dart`:

   ```dart
   static const inviteEmailScriptUrl = 'https://script.google.com/macros/s/.../exec';
   ```

7. Deploy the Firestore rules, which let the app record whether the email
   was sent:

   ```bash
   firebase deploy --only firestore --project homesync-g7
   ```

If you change `Code.gs` later, use **Deploy** > **Manage deployments** >
edit (pencil) > **Version: New version** > **Deploy**, so the URL stays the
same.

## Testing

```bash
node --test backend/apps-script
```

Runs the script with pretend Google services and checks the login checks,
limits and email content.

## Sharing instead

Every invitation can also be sent by hand: tap **Share** after inviting, or
the envelope icon next to an invited person on the Members screen. The
phone's share sheet opens with a ready-made message for Messages, WhatsApp
or any email app.
