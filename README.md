# HomeSync

Shared household organizer for CSEN 268 Group 7, based on the project outline
by Aidan Allen and Vaishnavi Patil.

This starter separates a Flutter mobile frontend from Firebase backend
configuration. It includes one placeholder dashboard. Household coordination,
login, photo uploads, and reminders will be built in later stages.

Start with [the Mac setup guide](docs/MAC_SETUP.md). It covers software
installation, creating the full native Flutter project, running the app,
connecting Firebase later, and publishing the whole project to GitHub.

## Folders

- `frontend/lib/main.dart`: starts the app.
- `frontend/lib/app.dart`: theme and initial screen.
- `frontend/lib/features/`: screens grouped by household feature.
- `frontend/lib/shared/`: reusable widgets, models, and service adapters.
- `frontend/assets/`: images and fonts to add later; register them in pubspec.yaml when used.
- `backend/`: Firebase rules, indexes, and a reserved Cloud Functions folder.
- `docs/`: setup instructions and the first feature milestones.
- `scripts/bootstrap_mac.sh`: generates missing platform projects and installs app packages.

Android, iOS, and web platform folders are generated on your Mac by the setup
script. They are not included in the downloaded starter yet. Commit them after
setup, along with `frontend/pubspec.lock`, to share a reproducible app.

## Current verification

The starter's JSON and shell syntax were checked in the preparation workspace.
Flutter is not installed there, so compilation and device testing must be
completed on your Mac. The setup script runs Flutter's analyzer after installing
dependencies. Firebase is deliberately not initialized in main.dart yet.
