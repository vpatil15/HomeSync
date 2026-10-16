#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
command -v flutter >/dev/null 2>&1 || {
  echo 'Install Flutter first. See docs/MAC_SETUP.md.'
  exit 1
}

# Generate platform files using the Flutter version installed on your Mac.
# Use a temporary app so existing HomeSync Dart files are never overwritten.
template_dir="$(mktemp -d)"
trap 'rm -rf "$template_dir"' EXIT
flutter create --empty --project-name homesync --org com.group7 \
  --platforms android,ios,web "$template_dir/app"

for platform in android ios web; do
  if [ ! -e "$project_root/frontend/$platform" ]; then
    cp -R "$template_dir/app/$platform" "$project_root/frontend/$platform"
  fi
done
if [ ! -e "$project_root/frontend/.metadata" ]; then
  cp "$template_dir/app/.metadata" "$project_root/frontend/.metadata"
fi

cd "$project_root/frontend"
flutter pub get
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage \
  firebase_messaging image_picker intl
dart format lib
flutter analyze
echo 'Setup complete. Run: cd frontend && flutter run -d chrome'
