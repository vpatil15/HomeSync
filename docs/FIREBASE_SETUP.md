# Connect HomeSync to Firebase

HomeSync uses Firebase for login (Authentication) and shared household data
(Cloud Firestore). Do these steps once. Only one teammate needs to create the
project; add the other as a member under Project settings > Users and
permissions.

## 1 Create the Firebase project

1. Go to https://console.firebase.google.com and click **Create a project**.
2. Name it `homesync` (Firebase may add a suffix, like `homesync-1a2b3`).
   Google Analytics is optional; you can turn it off.

## 2 Turn on email login

1. In the left menu open **Build > Authentication** and click **Get started**.
2. Under **Sign-in method**, choose **Email/Password**, enable the first switch,
   and click **Save**.

## 3 Create the database

1. Open **Build > Firestore Database** and click **Create database**.
2. Pick a location near you (for example `us-west1`). It cannot be changed later.
3. Choose **Start in production mode**. Our own rules are deployed in step 5.

## 4 Connect the app

In Terminal, sign in to Firebase with your Google account (a browser opens):

```bash
firebase login
```

Then generate the app's Firebase settings. Replace `<project-id>` with the ID
shown in the console under Project settings:

```bash
cd frontend
flutterfire configure --project=<project-id> --platforms=ios,android,web
```

This creates `lib/firebase_options.dart`, `ios/Runner/GoogleService-Info.plist`,
and `android/app/google-services.json`. These identify your project to the
app. They are not passwords, and they are safe to commit; the security rules
below are what protect the data.

If `flutterfire` is not found, add Dart tools to your PATH and try again:

```bash
export PATH="$PATH:$HOME/.pub-cache/bin"
```

## 5 Deploy the security rules

The rules in `backend/firestore.rules` decide who can read and change data.
Deploy them (and the database indexes) from the backend folder:

```bash
cd ../backend
firebase deploy --only firestore --project <project-id>
```

Run this again every time `firestore.rules` or `firestore.indexes.json` changes.

## 6 Run the app

```bash
cd ../frontend
flutter run
```

Sign up, create a household, and invite a roommate by name and email. When
they sign up with that email, the invite appears for them to accept.
