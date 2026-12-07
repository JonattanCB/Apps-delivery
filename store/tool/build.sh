#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dart run tool/configure_env.dart
case "${1:-android}" in
 android) flutter build apk -t lib/main.dart --debug ;;
 android-release) python3 ../tool/release.py check store; flutter build apk -t lib/main.dart --release ;;
 playstore) python3 ../tool/release.py build store --online ;;
 ios-simulator) flutter build ios -t lib/main.dart --simulator --debug ;;
 ios) flutter build ios -t lib/main.dart --release --no-codesign ;;
 *) echo "Usa android, android-release, ios-simulator o ios"; exit 2 ;;
esac
