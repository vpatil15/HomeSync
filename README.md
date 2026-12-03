# HomeSync

HomeSync is a mobile app for people who live together: roommates, couples
and families. It keeps chores, bills, shopping and household chat in one
place, so everyone knows what needs doing and who owes what.

This is our final project for **CSEN 268** (Group 7).

**Team:** Aidan Allen, Vaishnavi Patil

---

## At a glance

The app has five tabs along the bottom:

| Tab | What it's for | Plan |
|-----|---------------|------|
| 💬 **Bulletin Board** | Chat with your household and post activities | Free |
| 🛒 **Shopping List** | A shared grocery list and nearby stores | ⭐ Premium |
| ✅ **Chores** | Tasks, who does them, and who checks them off | Free |
| 💰 **Finances** | Shared costs, bills, and who owes whom | ⭐ Premium |
| ⚙️ **Settings** | Your profile, households, subscription, reminders and theme | Free |

Everything updates live, so a change on one phone appears on everyone's.

---

## Plans

| | Free | ⭐ Premium |
|---|:---:|:---:|
| **Price** | $0 | **$4.99 USD / month** or **$39.99 USD / year** (save 33%) |
| Bulletin Board (chat and activities) | ✅ | ✅ |
| Chores and approvals | ✅ | ✅ |
| Households and invites | ✅ | ✅ |
| Chore and bill reminders | ✅ | ✅ |
| Finances (expenses, bills, receipts, balances) | 🔒 | ✅ |
| Task Calendar | 🔒 | ✅ |
| Shopping List and nearby stores | 🔒 | ✅ |

- On the Free plan, Premium screens are **blurred and locked**, with a
  **Get the Subscription** card that shows the price and what's included.
  Small lock icons mark the Premium tabs.
- See or change your plan in **Settings → Subscription**.
- Each person has their own plan, saved with their account.

> **Note:** Payments aren't set up yet. For now, the **Premium** switch on
> the Subscription screen turns Premium on or off for free, so all features
> can be tried out.

---

## Features

### Your account
- Sign up with your name, email, date of birth and a password.
- Log in and log out. Change your password at any time.
- Add a profile picture from your camera or photo library.
- Choose a light, dark or system theme.

### Households
- **Create a household** with a name and address.
- **Invite roommates** by name and email. They get a free invite email,
  or you can share the invite link with any app on your phone.
- Resend or cancel an invite that hasn't been accepted yet.
- Invitations you receive appear as cards you can **Join** or **Decline**.
- See everyone in the **Members** list, including who is still invited.
- Belong to more than one household, leave one, rejoin it, or delete a
  household you own.

### Bulletin Board
- **Household summary** at the top: everyone's pictures, the household
  name, how many tasks you have due today, and how many bills are due this
  week. Tap the tasks chip to open the calendar.
- **Messages** look like a familiar chat app:
  - Your messages are on the right in a colored bubble; everyone else's are
    on the left, with their name and picture.
  - Messages are grouped by person and separated by day (Today, Yesterday,
    and so on), with the time on each one.
  - Add a photo to any message, and tap a photo to see it full screen.
- **Activities**: post plans or events for the household, with a title and
  a description.

### Chores
- **Create a task** with a due date, a difficulty (easy, medium or hard),
  and a repeat setting (never, daily, weekly or monthly).
- Choose **who does it** and **who approves it**.
- **Mark it done** when you finish. The approver then approves it or sends
  it back. A repeating task automatically comes back for its next date.
- Change the approver, or hand your place on a task to another member.
- Any member can delete a completed task.
- **Calendar** ⭐: the calendar button shows how many tasks are due today and
  opens a month view with each day's tasks.

### Finances ⭐ Premium
- **Add an expense**, pick a category (Groceries, Rent, Utilities,
  Household, Eating out or Other), and split it equally or with custom
  amounts.
- **Attach receipt photos**, several per expense.
- Filter expenses by category, and see this month's household total and
  your own share.
- **Bills** can repeat weekly or monthly, or happen once. Paying a bill
  records it as an expense and moves it to its next due date.
- **Balances** show who owes whom. **Settle up** to record a payment, and
  view or remove past payments in the payment history.

### Shopping List ⭐ Premium
- Search for groceries and add them to the household's shared list.
- Change quantities, remove items and view the cart.
- **Nearby stores**: a map with pins for the grocery stores near you,
  found with Google Places. **Explore Nearby Stores** opens a full map
  with a list of stores, nearest first, and their distance. Tap a store to
  see it on the map, or move the map and tap **Search this area**.

### Subscription
- **Settings → Subscription** shows your plan, the prices ($4.99 USD / month or $39.99 USD / year),
  and what's included with Premium and what's always free.
- A **Premium** switch turns the Premium screens on or off (until payments
  are added).

### Reminders
Reminders are scheduled on your phone, so they're free and work offline.
Turn each type on or off in **Settings**.

- **Chore reminders**
  - 9 AM on the day a task is due.
  - The next morning if a task is overdue.
  - At 9 AM or 6 PM when a task is waiting for your approval.
- **Bill reminders**
  - 9 AM the day before a bill is due, and on the due date.
  - The next morning if a bill is overdue.

The app asks for permission to send notifications the first time you turn
reminders on. If you said no before, it offers a shortcut to your phone's
Settings.

### Push notifications
Sent with **Firebase Cloud Messaging**, so your housemates hear about
changes as they happen:

- A new **Bulletin Board message**.
- A **new task** you're working on, a task **waiting for your approval**,
  and your task being **approved**.
- A new **bill or expense** shared with you.
- A new **shopping list item** (if Shopping list updates is on).

Cloud Functions on Firebase watch the household's data and send these, so
the app never sends notifications itself. The switches in **Settings**
decide which ones you get. See
[backend/functions/README.md](backend/functions/README.md) for setup.

---

## Coming soon
- Real payments for the Premium subscription
- Directions and opening hours for nearby stores
- Email verification for new accounts

---

## Getting started

You'll need Flutter installed, plus Xcode (for iPhone) or Android Studio
(for Android).

1. Follow [docs/MAC_SETUP.md](docs/MAC_SETUP.md) to set up your computer.
2. Follow [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md) to connect the
   app to Firebase.
3. Run the app:

   ```bash
   cd frontend
   flutter pub get
   flutter run
   ```

4. Run the tests:

   ```bash
   flutter test
   ```

---

## Built with

| Tool | What we use it for |
|------|--------------------|
| Flutter and Dart | Building the app for iPhone and Android |
| Firebase Authentication | Sign up, log in and passwords |
| Cloud Firestore | Saving and syncing household data and photos |
| Google Apps Script | Sending invite emails for free |
| Google Maps and Places | The map and nearby stores |
| Firebase Cloud Messaging and Cloud Functions | Push notifications between housemates |
| flutter_local_notifications | Chore and bill reminders |

---

## Project folders

| Folder | What's inside |
|--------|---------------|
| `frontend/` | The Flutter app |
| `frontend/lib/features/` | One folder per part of the app (chores, expenses, shopping, subscription, and so on) |
| `frontend/test/` | Automated tests |
| `backend/` | Firebase security rules, indexes and the invite email script (see [backend/README.md](backend/README.md)) |
| `docs/` | Setup guides and the roadmap |
| `scripts/` | Helper scripts for setting up a Mac |
