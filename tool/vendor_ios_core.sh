#!/bin/sh
# Copies the NativeUIKit Swift core into the Flutter plugin for CocoaPods users.
# Run before `flutter pub publish`; `--check` fails if the copy is stale (for CI).
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/native/ios/NativeUIKit/Sources/NativeUIKit/"
dst="$root/flutter/native_ui_kit/ios/Vendor/NativeUIKit/"
if [ "${1:-}" = "--check" ]; then
  diff -r "$src" "$dst" >/dev/null || { echo "Vendored iOS core is stale: run tool/vendor_ios_core.sh" >&2; exit 1; }
  exit 0
fi
mkdir -p "$dst"
rsync -a --delete "$src" "$dst"
echo "Vendored $(find "$dst" -name '*.swift' | wc -l | tr -d ' ') Swift files into $dst"
