#!/usr/bin/env bash
# App Store screenshots from the iOS simulator against the demo server (ADR-062).
# Usage: tool/store_screenshots.sh <simulator-udid> <enroll-link> <out-dir> [test]
# [test] defaults to the store pictures; integration_test/website_screenshots_test.dart
# takes those of single features for the website.
# The simulator is erased first, so the link is used for a fresh sign-in.
set -euo pipefail
SIM=$1 LINK=$2 OUT=$3 TEST=${4:-integration_test/store_screenshots_test.dart}
mkdir -p "$OUT"
xcrun simctl shutdown "$SIM" 2>/dev/null || true
xcrun simctl erase "$SIM"
xcrun simctl boot "$SIM"
xcrun simctl bootstatus "$SIM" >/dev/null
# No permission prompts over the screenshots.
for p in camera location photos; do xcrun simctl privacy "$SIM" grant "$p" de.wahlgbr.schlagkartei; done
xcrun simctl status_bar "$SIM" override --time 9:41 --dataNetwork wifi --wifiMode active \
  --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
cd "$(dirname "$0")/.."
flutter drive --driver=test_driver/integration_test.dart \
  --target="$TEST" \
  --dart-define=ENROLL_LINK="$LINK" -d "$SIM" 2>&1 |
  while IFS= read -r line; do
    echo "$line"
    case $line in
      *"SHOT "*) xcrun simctl io "$SIM" screenshot "$OUT/${line##*SHOT }.png" >/dev/null 2>&1 ;;
    esac
  done
