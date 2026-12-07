#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
dart run tool/configure_env.dart
case "${1:-android}" in
  android) python3 ../tool/release.py check delivery; flutter build apk --release ;;
  android-debug) flutter build apk --debug ;;
  playstore) python3 ../tool/release.py build delivery --online ;;
  web) flutter build web --release ;;
  ios-simulator) flutter build ios --simulator --no-codesign ;;
  *) echo 'Usa: bash tool/build.sh [android|web|ios-simulator]' >&2; exit 1 ;;
esac
