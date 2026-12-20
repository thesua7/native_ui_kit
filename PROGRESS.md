# PROGRESS — native_ui_kit

Resume from here after a restart: read only this file.

## Status
- [x] M1 Repo skeleton + native/ iOS Swift Package + Android library build standalone
- [ ] M2 Pigeon + Alert end-to-end (iOS sim + Android emulator)
- [ ] M3 Components 2–12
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

## Open issues
- none

## Test counts (latest)
- Swift: 18/18 (10 on macOS `swift test`, 18 on iOS simulator)
- Android: 16/16 (JUnit + Robolectric)
