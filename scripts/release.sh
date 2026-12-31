#!/usr/bin/env bash
# Tests, builds dist/know-the-prices-<version>.apk, then installs it if a phone is connected.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(sed -nE 's/^version: *([^+ ]+).*/\1/p' project/pubspec.yaml)"
apk="know-the-prices-$version.apk"
docker compose run --rm flutter bash -euc "
  flutter test --timeout 40s
  flutter build apk --release --target-platform android-arm64
  cp build/app/outputs/flutter-apk/app-release.apk /dist/$apk"
echo "النسخة جاهزة: dist/$apk"
scripts/install.sh "dist/$apk" || { [ $? -eq 2 ] && echo "تم البناء دون تثبيت."; }
