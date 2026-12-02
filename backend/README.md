# HomeSync backend

Firebase is the backend. There is no separate server to run:

- **Firebase Authentication** handles sign up, login and password resets.
- **Cloud Firestore** stores profiles, households, members, invitations,
  chores, expenses, bills, payments and receipt photos. The app listens to it live, so changes appear on every phone.
- **Security rules** (`firestore.rules`) run on Google's servers and decide
  who may read or change each document. They are the real protection; the
  app's own checks are only for friendly error messages.

First-time setup is in [../docs/FIREBASE_SETUP.md](../docs/FIREBASE_SETUP.md).

## Data structure

| Path | What it holds | Who can read / write |
| --- | --- | --- |
| `users/{uid}` | Name, email, date of birth, `householdId`, notification and theme settings, `isPremium`, `fcmTokens` (this person's phones, for push notifications) | Only that person |
| `households/{id}` | Household name, `ownerId`, address | Active members |
| `households/{id}/members/{email}` | Name, email, `status` (`invited` / `active`), `role` (`owner` / `member`), `uid` | Active members; the invited person can read and accept their own |
| `households/{id}/chores/{choreId}` | Title, due date, repeat, difficulty, collaborators, approver, status | Active members |
| `households/{id}/expenses/{expenseId}` | Title, `amountCents`, `paidById`, `shares` (each person's part), category, date, `receiptIds` (its receipt photos) | Active members |
| `households/{id}/bills/{billId}` | Name, `amountCents`, due date, repeat, `splitBetweenIds`, `isPaid` | Active members |
| `households/{id}/payments/{paymentId}` | `fromId` paid `toId` an `amountCents` (settle up) | Active members read; only the two people involved add or delete |
| `households/{id}/receipts/{receiptId}` | One receipt photo (`image`, under 1 MB); an expense can have up to 8 | Active members |
| `households/{id}/memberPhotos/{uid}` | A member's profile picture (`image`, under 1 MB) | Active members read; only that person writes |
| `households/{id}/bulletinPhotos/{messageId}` | The photo attached to a Bulletin Board message (`image`, under 1 MB) | Active members read; the message's author creates it |

Members are stored by **email** because people are invited by email before
they have an account. Chores, expenses and bills refer to members by the
same email id.

Money is stored in whole **cents** (`1250` = $12.50) so amounts always add
up exactly. Balances are not stored; the app works them out from expenses
and payments, so they can never get out of step.

Receipt photos are stored inside Firestore, in their own collection, because
Cloud Storage needs the paid Blaze plan. The app shrinks each photo before
saving it, so it fits in one document (1 MB limit).

## Rules enforced on the server

- You only see a household after you have joined it.
- Only members who have joined can invite people. Anyone can cancel an
  invitation; only the owner can remove members; the owner cannot leave.
- An invitation can only be accepted by the person whose login email matches.
- A chore's approver must always be one of its collaborators.
- Only a collaborator can mark a chore done, and only the approver can
  approve it or send it back.
- Expense and bill amounts must be more than zero, and each one must be
  split with at least one person.
- A payment can only be recorded by one of the two people in it, and it
  cannot be edited afterwards.
- Receipt photos must be under 1 MB.

## Files

| File | Purpose |
| --- | --- |
| `firebase.json` | Tells the Firebase CLI where the rules and indexes are |
| `firestore.rules` | Security rules |
| `firestore.indexes.json` | Index that lets people look up invitations by email |
| `storage.rules` | Locked (receipt photos are kept in Firestore instead) |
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

## Invitation emails

Invitations are emailed for free by a Google Apps Script in `apps-script/`.
See [apps-script/README.md](apps-script/README.md) for the 5-minute setup.

`functions/` holds the same emails as Cloud Functions, for if the project
moves to the Blaze plan later; see [functions/README.md](functions/README.md).
