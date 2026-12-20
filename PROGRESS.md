# PROGRESS — native_ui_kit

Resume from here after a restart: read only this file.

## Status
- [x] M1 Repo skeleton + native/ iOS Swift Package + Android library build standalone
- [x] M2 Pigeon + Alert end-to-end (iOS sim + Android emulator)
- [ ] M3 Components 2–12 (done: 2 action sheet, 3 text input, 12 context menu; next: 4–6 pickers, then 7–11)
- [ ] M4 Theming + queue policy + lifecycle hardening
- [ ] M5 native_ui_kit_test
- [ ] M6 CI, README, CHANGELOG, screenshots
- [ ] M7 (optional) Hijri date picker

## Environment
- Flutter 3.50.1 stable (no fvm global set → system Flutter). Xcode 27.3. JDK 21. AGP 9.3.1, Kotlin 2.4.20 (AGP built-in), Gradle 9.5.1.
- Devices: iPhone 18 Pro 8791836B-20FB-46E8-ACEB-124008CB0552, iPad Pro 13-inch (M5) 8741555A-891A-4720-976F-8D9611795130, Android emulator-5554 (Pixel_10_Pro).
- Commands: `cd native/ios/NativeUIKit && swift test`; iOS UIKit tests: `xcodebuild test -scheme NativeUIKit -destination 'platform=iOS Simulator,id=<iPhone id>'`;
  `cd native/android && ./gradlew :nativeuikit:testDebugUnitTest :nativeuikit:ktlintCheck :nativeuikit:detekt -q`.
- Wrap every slow command with a time limit: `perl -e 'alarm N; exec @ARGV' cmd </dev/null`.

## Decisions
- pub.dev names `native_ui_kit` / `native_ui_kit_test` were free (HTTP 404) on 2026-12-20.
- Dates are timezone-free `CalendarDate(year, month, day)` / `TimeOfDay(hour, minute)` in every layer (no DateTime/Date crossing the bridge).
- Results: Swift `Result<T?, NativeUIError>` + async/await; Kotlin `ResultCallback<T>` with sealed `NativeUIResult` (no coroutines dependency). Cancel = success(null).
- Swift package also declares macOS 12 so `swift build`/`swift test` run on the Mac host; all UIKit code is behind `#if canImport(UIKit)`. UIKit tests run with xcodebuild on the simulator.
- Android hosting: FragmentActivity → `NativeDialogFragment` + Fragment Result API (survives rotation; `NativeUI.onActivityRecreated` rebinds). Plain Activity (e.g. FlutterActivity) → plain Dialog. Orphan dialogs restored after process death are dismissed (their caller no longer exists).
- Android theme: inherit host if its theme is Material 3 and no light/dark override; otherwise `ContextThemeWrapper(Theme.NativeUIKit)` (M3 DayNight) + Dynamic Color. Tint: content-based Dynamic Color on API 31+, plus button text tint everywhere.
- Alert on Android: ≤3 actions → dialog buttons (cancel → negative); >3 → list + cancel button. Back/outside tap → null.
- Robolectric's own downloader can't follow Maven Central redirects → Gradle fetches `android-all-instrumented` and tests run with `robolectric.offline=true`.
- detekt 1.23 doesn't support Kotlin 2.4 → detekt 2.0.0-alpha.8 (`dev.detekt`). ktlint via org.jlleitschuh 15.0.1 (ktlint_official, 140 cols).
- iOS context menu: there is no public API to open a `UIContextMenuInteraction` programmatically (checked iOS 27.3 SDK headers). Plan: iOS 16+ `UIEditMenuInteraction.presentEditMenu` anchored to the rect; iOS 15 → action-sheet popover anchored to the rect.

- Flutter 3.50 deprecates `package:flutter/material.dart` → plugin and example depend on `material_ui` (^1.14.0).
- Pigeon 29's generated Swift is not Swift 6 data-race clean → only the Flutter bridge target uses Swift 5 mode; NativeUIKit core is Swift 6.
- Pigeon 29 generates `suspend` Kotlin host methods → bridge depends on kotlinx-coroutines-android (core stays callback-based, no coroutines).
- Plugin consumes native/ without copying: Android `sourceSets` add native/android/nativeuikit src+res+manifest and apply its `dependencies.gradle.kts` (namespace io.github.thesua7.nativeuikit); iOS plugin Package.swift resolves the repo root via `#filePath` (symlink-safe) and uses `.package(path:)`. When native/ is absent (published copy) they fall back to Maven `io.github.thesua7:nativeuikit` / the git-tagged Swift package.
- Added `NativeUI.dismissAll()` (closes visible UI, queued calls return null) — needed for integration tests and useful on sign-out.
- Example: `MainActivity : FlutterFragmentActivity`; `SemanticsBinding.ensureSemantics()` so UI automation can read the Flutter tree.
- Emulator /data is 93% full (other apps, not touched) → manual MCP checks use `flutter build apk --profile --target-platform android-arm64` (29 MB); the debug APK (164 MB) no longer installs. Integration tests still run via `flutter test integration_test -d emulator-5554` (passed before storage ran out — rerun after freeing space if needed).
- mobile MCP's element list on iOS does not include UIAlertController windows → native iOS UI is checked with `maestro inspect_screen` (+ result log via mobile MCP). `adb uiautomator dump` on the Android 17 emulator returns another app's tree → Android checks use mobile MCP lists.

- iOS action sheets have no icons (UIAlertController has no public image API; KVC `image` is private) — icons show in iOS context menus and Android sheets/menus.
- iOS: presentation waits (≤3 s, 50 ms polls) while the top view controller is mid-transition, and action handlers dismiss a still-presented controller before completing — fixes a stuck queue seen with iOS 27 popover action sheets (handler fired but sheet stayed on screen).
- Anchor rects are window coordinates in points/dp (= Flutter global logical pixels). `NativeUI.anchorOf(context)` helper in Dart.
- Android icons: `NativeMenuItem.androidIcon` is a host drawable name resolved with `Resources.getIdentifier` (apps keep them via res/raw/keep.xml when shrinking).

## Open issues
- none

## MCP checks done
- Alert: iOS (iPhone 18 Pro) native UIAlertController seen in hierarchy; Delete → `alert → 1`, Cancel → `alert → null`. Android (Pixel 10 Pro): Material dialog (alertTitle, Cancel/Delete) in tree; queued 2nd alert opened after the 1st closed; Cancel → `alert → null`.

- Batch A (iOS): action sheet popover seen (Share/Duplicate/Delete) → Duplicate = 1, outside tap = null; text input field focused with initial text/hint, typed → "Holiday Trip"; secure PIN field → Cancel = null; edit menu above the row → Paste = 1, outside tap = null.
- Batch A (Android): Material bottom sheet (title/message/rows/Cancel) → Delete = 2; TextInputLayout (counter 7/20) → "Holiday Trip"; secure dialog window has `fl=… SECURE …` (dumpsys); PopupMenu below the row → Copy = 0, BACK = null.

## Test counts (latest)
- Swift: 24/24 on iOS simulator
- Android: 23/23 (JUnit + Robolectric)
- Dart: 15/15 unit; integration (alert_test) 4/4 on iPhone 18 Pro and 4/4 on emulator-5554
