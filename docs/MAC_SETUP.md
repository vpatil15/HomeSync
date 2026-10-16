# HomeSync step by step on a Mac

You will type commands in Terminal on your own Mac. Nothing here has installed
software on your Mac or created your GitHub repository yet. Run one block at a
time. If a command fails, stop and share its error before proceeding.

## 1 Install the basic tools

Open Spotlight with Command + Space, search for Terminal, and open it.

Install Apple's command line tools, which include Git:

```bash
xcode-select --install
```

Follow the dialog and wait until installation finishes. If already installed,
continue. Check:

```bash
git --version
```

Install Visual Studio Code from https://code.visualstudio.com/ and Google
Chrome from https://www.google.com/chrome/ if they are not already installed.
We will use Chrome for the first quick UI check, then a phone emulator.

## 2 Install Flutter and Dart

Follow https://docs.flutter.dev/install/quick and select macOS.

1. Open VS Code and click Extensions in the left sidebar.
2. Search for Flutter and install the Flutter extension published by Dart Code.
   It includes the Dart extension.
3. Press Command + Shift + P and select `Flutter: New Project`.
4. If prompted for an SDK, select `Download SDK`. Choose a development folder
   such as `~/development`, then `Clone Flutter`.
5. Click `Add SDK to PATH`. Restart VS Code and Terminal.
6. Cancel the sample project prompt if it remains; we will use HomeSync.

Flutter includes the Dart SDK; no separate Dart installation is needed.

```bash
flutter --version
dart --version
flutter doctor
```

Flutter and Chrome should be detected for our first run. Android and Xcode
warnings are addressed when setting up those platforms below.

## 3 Put the starter on your Mac

Download HomeSync-Starter.zip, then double-click it in Finder to unzip.
Move the resulting `homesync` folder to a `Projects` folder in your home folder.
Create Projects in Finder if needed. The folder should be `~/Projects/homesync`.

In VS Code choose File > Open Folder and select this homesync folder.

In Terminal:

```bash
cd ~/Projects/homesync
bash scripts/bootstrap_mac.sh
```

The script generates Android, iOS, and web folders using your installed Flutter
SDK. It preserves our app files, installs packages, formats Dart, and runs the
analyzer. Downloads can take several minutes. It can be rerun after a failed
download; existing platform folders are left in place.

The script installs these packages using `flutter pub add`, which selects
compatible versions and records them in pubspec.yaml and pubspec.lock:

| Package | Later use |
| --- | --- |
| firebase_core | Connect the app to Firebase |
| firebase_auth | Signup, login, logout |
| cloud_firestore | Shared household data |
| firebase_storage | Store receipt and task photos |
| firebase_messaging | Receive push notifications |
| image_picker | Choose or take photos |
| intl | Format dates and amounts |

They are installed for the planned app, but the starter screen does not use
Firebase yet. We do not need React, Python, Express, or MongoDB for this stack.

## 4 Run your first screen

```bash
cd ~/Projects/homesync/frontend
flutter run -d chrome
```

Expected result: a HomeSync page with a welcome message and placeholder feature
cards. This confirms the Flutter UI works; it does not test mobile camera,
notifications, Firebase, or login. In Terminal press `q` to stop the app.

## 5 Set up Android development

Install Android Studio from https://developer.android.com/studio and complete
its setup wizard. Follow the macOS tab of
https://docs.flutter.dev/platform-integration/android/setup for the current SDK
requirements.

1. In Android Studio, open More Actions > SDK Manager.
2. Install the required Android SDK platform and SDK Tools listed in that guide,
   including Command-line Tools, Platform-Tools, Build-Tools, and Emulator.
3. Open More Actions > Virtual Device Manager, create a phone, and download a
   system image matching your Mac's CPU. Start it with its play button.
4. In Terminal review and accept the licenses, then check your setup:

```bash
flutter doctor --android-licenses
flutter doctor
flutter devices
```

From `~/Projects/homesync/frontend`, run `flutter run` and select the Android
emulator if prompted. Check that the same starter screen appears.

## 6 iPhone development can follow

If you need iPhone testing, install full Xcode from the Mac App Store and
follow https://docs.flutter.dev/platform-integration/ios/setup to complete
Xcode, simulator runtimes, and CocoaPods setup. Command line tools alone do
not provide the iPhone simulator. Open a simulator, check `flutter devices`,
then run `flutter run` from frontend. Start with Android if you want to avoid
setting up both mobile environments at once.

## 7 Create and upload the GitHub repository

The easiest repeatable path uses GitHub CLI. Install Homebrew using the
instructions at https://brew.sh if you do not have it. Follow its printed
Next steps to put `brew` on PATH, then reopen Terminal.

```bash
brew install gh
gh auth login
```

Select GitHub.com, HTTPS, and browser login. Complete the sign-in in your
browser and allow GitHub CLI to configure Git authentication if prompted.
Never paste passwords or tokens into a source file or chat.

Create a local Git history from the project root:

```bash
cd ~/Projects/homesync
git init -b main
```

Check whether your author information exists:

```bash
git config user.name
git config user.email
```

If missing, set it for this repository using your own details. For privacy,
you can use the exact noreply address shown in GitHub Settings > Emails:

```bash
git config user.name "YOUR NAME"
git config user.email "YOUR GITHUB EMAIL OR NOREPLY ADDRESS"
```

Stage, inspect, and commit the starter:

```bash
git add .
git status
git diff --cached --stat
git commit -m "Initialize HomeSync Flutter frontend and Firebase backend structure"
```

All folders containing `.gitkeep` will appear on GitHub. Git does not track
empty directories by themselves. Packages and build outputs are excluded;
`frontend/pubspec.lock` and generated platform source files should be committed.

Create a private GitHub repository and push the complete project in one command:

```bash
gh repo create homesync --private --source=. --remote=origin --push
gh repo view --web
```

This creates a repository under your signed-in account. Private is a sensible
default for a course project. If you already have a repository called homesync,
use an unused name such as homesync-csen268 in the create command.

Expected result: the GitHub page shows README.md, frontend, backend, docs, and
scripts, with Android/iOS/web folders under frontend if setup completed.
In Settings > Collaborators, invite your project partner when ready.

Check the upload:

```bash
git status
git remote -v
```

Expected status: `nothing to commit, working tree clean`.

For future changes, always return to the root and use:

```bash
cd ~/Projects/homesync
git add .
git diff --cached --stat
git commit -m "Describe the change you made"
git push
```

## 8 Connect Firebase in the next development stage

Do this after the initial UI works and the repository is uploaded.
Install the current Node.js LTS from https://nodejs.org/ or a user-owned Node
version manager. Node is needed for Firebase CLI, not for Flutter itself.
Then check and install:

```bash
node --version
npm --version
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

If `flutterfire` is not found, add Dart's executable folder to PATH. On the Mac
default zsh shell, run once:

```bash
echo 'export PATH="$PATH:$HOME/.pub-cache/bin"' >> ~/.zshrc
source ~/.zshrc
flutterfire --version
```

If npm reports EACCES, use a user-owned Node version manager instead of running
the install with sudo.

1. Sign in at https://console.firebase.google.com/ and create a HomeSync project.
   Firebase project IDs are globally unique; let the console assign a suffix.
2. In Build > Authentication, enable Email/Password.
3. Create a Firestore database in production mode and select a suitable region.
4. Return to Terminal and run from frontend:

```bash
cd ~/Projects/homesync/frontend
flutterfire configure
```

Choose that Firebase project and the platforms you intend to test. This
generates `lib/firebase_options.dart` and platform configuration. Use the
initialization example printed by FlutterFire when implementing authentication;
main.dart is intentionally left offline in this starter.

Select the same Firebase project for the backend directory:

```bash
cd ~/Projects/homesync/backend
firebase use --add
```

Choose your project and alias `default`. This creates backend/.firebaserc.
The rules and indexes are already provided; you do not need `firebase init` to
overwrite them. No deployment is necessary for the first screen.

Cloud Storage and deployed Cloud Functions can have billing requirements. Check
the current Firebase console requirements when adding photos and reminders.
Do not create or deploy these services just to run the starter. FCM also needs
platform permissions and trusted sending logic; installing its package alone
does not implement reminders.

Firebase mobile configuration identifies your project and is not a server
secret. Access must be protected by proper Firebase rules. Never commit an
Admin SDK service account key, private key, signing key, or a secret .env file.

## First milestone checklist

- Flutter is available in Terminal.
- The bootstrap script finishes and `flutter analyze` passes.
- The starter screen appears in Chrome and then on an Android device/emulator.
- GitHub contains the whole folder structure on main.
- Login, live data, camera, and notifications are clearly still future work.

## Official references

- Flutter setup: https://docs.flutter.dev/install/quick
- Flutter app creation: https://docs.flutter.dev/reference/create-new-app
- Android setup: https://docs.flutter.dev/platform-integration/android/setup
- iOS setup: https://docs.flutter.dev/platform-integration/ios/setup
- Firebase Flutter setup: https://firebase.google.com/docs/flutter/setup
- Firebase CLI: https://firebase.google.com/docs/cli
- GitHub repository creation: https://cli.github.com/manual/gh_repo_create
