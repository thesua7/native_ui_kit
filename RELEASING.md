# Releasing

All four artifacts share one version (semver). Publishing needs the owner's go-ahead.

1. Bump the version in `native/android/gradle.properties`, `NativeUIKit.podspec`,
   `flutter/native_ui_kit/pubspec.yaml`, `flutter/native_ui_kit/ios/native_ui_kit.podspec`,
   `flutter/native_ui_kit/ios/native_ui_kit/Package.swift`,
   `flutter/native_ui_kit/android/build.gradle.kts`, `flutter/native_ui_kit_test/pubspec.yaml`
   and the README install snippets. Add the CHANGELOG entries.
2. `tool/vendor_ios_core.sh` so CocoaPods users get the current Swift core.
3. CI green on `main` (Dart, Android core, iOS core, example builds incl. release/R8 and CocoaPods).
4. Tag: `git tag -a 0.2.0 -m "0.2.0" && git push origin 0.2.0` (Swift Package Manager resolves
   this tag).
5. Android core: publish `io.github.thesua7:nativeuikit` to Maven Central (signed, from CI).
6. iOS core: `pod trunk push NativeUIKit.podspec` (only for native iOS apps using CocoaPods).
7. Flutter: `flutter pub publish` in `flutter/native_ui_kit`, then in `flutter/native_ui_kit_test`
   (remove `pubspec_overrides.yaml` from the upload, it is in `.pubignore`).
