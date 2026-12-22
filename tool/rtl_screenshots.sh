#!/bin/sh
# Takes RTL (Arabic) screenshots of every component into docs/screenshots/<platform>/<name>_rtl.png.
# Usage: tool/rtl_screenshots.sh ios <simulator-udid> | android <adb-serial>
# iOS: set the simulator to Arabic first. Android: the script switches the app itself.
set -eu
platform=$1
device=$2
root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/docs/screenshots/$platform"
cd "$root/flutter/native_ui_kit/example"
flutter test integration_test/screenshots/rtl_screenshots_test.dart -d "$device" \
  --dart-define=SCREENSHOTS=true </dev/null 2>&1 | while IFS= read -r line; do
  case "$line" in
    *READY*)
      # Android: switch only the example app to Arabic once it runs (no root needed).
      [ "$platform" = android ] && adb -s "$device" shell cmd locale set-app-locales \
        io.github.thesua7.native_ui_kit_example --locales ar
      ;;
    *SHOT:*)
      name=${line##*SHOT:}
      file="$out/${name}_rtl.png"
      if [ "$platform" = ios ]; then
        xcrun simctl io "$device" screenshot "$file" >/dev/null 2>&1
      else
        adb -s "$device" exec-out screencap -p > "$file"
      fi
      sips --resampleWidth 1000 "$file" >/dev/null 2>&1 || true
      echo "saved $file"
      ;;
    *"All tests passed"*|*"Some tests failed"*|*Error*) echo "$line" ;;
  esac
done
