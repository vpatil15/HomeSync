# HomeSync backend

Firebase is the backend. There is no separate server to run:

- **Firebase Authentication** handles sign up, login and password resets.
- **Cloud Firestore** stores profiles, households, members, invitations and
  chores. The app listens to it live, so changes appear on every phone.
- **Security rules** (`firestore.rules`) run on Google's servers and decide
  who may read or change each document. They are the real protection; the
  app's own checks are only for friendly error messages.

First-time setup is in [../docs/FIREBASE_SETUP.md](../docs/FIREBASE_SETUP.md).

## Data structure

| Path | What it holds | Who can read / write |
| --- | --- | --- |
| `users/{uid}` | Name, email, date of birth, `householdId`, notification and theme settings | Only that person |
| `households/{id}` | Household name, `ownerId`, address | Active members |
| `households/{id}/members/{email}` | Name, email, `status` (`invited` / `active`), `role` (`owner` / `member`), `uid` | Active members; the invited person can read and accept their own |
| `households/{id}/chores/{choreId}` | Title, due date, repeat, difficulty, collaborators, approver, status | Active members |

Members are stored by **email** because people are invited by email before
they have an account. Chores refer to members by the same email id.

## Rules enforced on the server

- You only see a household after you have joined it.
- Only members who have joined can invite people. Anyone can cancel an
  invitation; only the owner can remove members; the owner cannot leave.
- An invitation can only be accepted by the person whose login email matches.
- A chore's approver must always be one of its collaborators.
- Only a collaborator can mark a chore done, and only the approver can
  approve it or send it back.

## Files

| File | Purpose |
| --- | --- |
| `firebase.json` | Tells the Firebase CLI where the rules and indexes are |
| `firestore.rules` | Security rules |
| `firestore.indexes.json` | Index that lets people look up invitations by email |
| `storage.rules` | Locked until receipt photos are built |
| `functions/` | Reserved for Cloud Functions (reminders) later |

Deploy changes to rules or indexes with:

```bash
firebase deploy --only firestore --project <project-id>
```

## Known limitation

Accepting an invitation checks that the login email matches, but email
addresses are not verified yet. Someone could sign up with a roommate's
email before the roommate does and accept their invitation. Adding email
verification (and requiring `request.auth.token.email_verified` in the
rules) closes this gap.
