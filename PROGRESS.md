# PROGRESS — native_ui_kit

Resume from here after a restart: read only this file.

## Status
- [x] M1 Repo skeleton + native/ iOS Swift Package + Android library build standalone
- [x] M2 Pigeon + Alert end-to-end (iOS sim + Android emulator)
- [x] M3 Components 2–12 — all 12 components done
- [x] M4 Theming + queue policy + lifecycle hardening
- [x] M5 native_ui_kit_test
- [x] M6 CI, README, CHANGELOG, screenshots
- [~] M7 (optional) Hijri date picker — skipped at the user's request (built, then removed before commit)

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

- Pickers: iOS = SwiftUI `DatePicker` in a page sheet (graphical date / wheel time / start+end form for ranges; Cancel/Done + swipe-down = cancel). Android = `MaterialDatePicker` / `MaterialTimePicker`; they require a `FragmentActivity` (else `unsupported`). If the host theme is not Material 3, a generated complete M3 picker theme (`themes_pickers.xml`) is used so non-Material hosts don't crash. Listeners are re-bound to the restored fragment after rotation (`DialogHost.track`).
- Dates cross the bridge as y/m/d (no time zones); Dart returns local-midnight `DateTime`, `TimeOfDay`, `DateTimeRange` (from material_ui).
- iOS 12/24h override uses the locale keyword `@hours=h23|h12` (honoured on iOS 16+, ignored earlier → device setting).

- Share: result is the chosen target (iOS activity type / Android package via `EXTRA_CHOSEN_COMPONENT` + a runtime, not-exported receiver) or `null`. Android completes when the host activity resumes. Files inside the app's cache/files dirs are shared in place, others are copied to `cache/nativeuikit_share` (cleared on the next share); library-owned `NativeUIFileProvider`, authority `${applicationId}.nativeuikit.fileprovider`, temporary read grants only.
- Toast: not queued; a new toast replaces the visible one (old completes `false`). iOS banner lives in its own pass-through `UIWindow`; only the banner's frame (reported via GeometryReader into a `HitRegion`) takes touches — SwiftUI hosting views return the hosting view for every point, so plain hit-testing can't tell banner from empty space.
- HUD: own window on iOS (level alert+1), non-cancelable Material dialog on Android, re-shown after activity recreation. `dismissAll` also hides toast and HUD.
- Haptics: `View.performHapticFeedback` (follows system setting, needs no permission), so the library declares **no** permission at all — not even VIBRATE (least privilege).
- Review: returns whether the flow ran; the store decides if a prompt appears.

- Lifecycle: `DialogHost` keeps a weak reference to the activity that shows each fragment, so `cancelAll()` still closes it after the provider detached (engine detach in add-to-app hosts). Verified by `LifecycleTest`.
- RTL on Android needs the host's `android:supportsRtl="true"` (documented); library layouts use start/end. Verified by a Robolectric `ar-ldrtl` test.

- M5: `native_ui_kit_test` — `FakeNativeUI` (install/uninstall via `NativeUI.debugOverride`), sealed `NativeUICall` types, `whenAlert/whenActionSheet/whenDatePicker/...`, `whenAnyCancel`, `whenError<C>`, `calls`, `callsOf<C>`, `verifyShown<C>`, `verifyNotShown<C>`, `isLoading`. Unstubbed modal call → StateError naming the stub. Monorepo uses `pubspec_overrides.yaml`; the published pubspec depends on `native_ui_kit: ^0.1.0`. 6 tests.

- M6: CI (Dart, Android, iOS + SwiftLint strict, example builds), root `Package.swift` so the SwiftPM URL resolves, `NativeUIKit.podspec`, plugin podspec depends on it, README (USP first), CHANGELOGs, CONTRIBUTING. SwiftLint installed via Homebrew and clean (strict). Light/dark screenshots for 10 components on iPhone 18 Pro and the Pixel emulator (resized to 1000 px). Publish dry-run only (nothing published).

- Text input validation (post-M6): `TextInputRules` + `TextInputValidator` in both cores. The regex is compiled once per dialog. Checks run on every change; OK is disabled while invalid; the error shows after the first edit (Android `TextInputLayout.error`, iOS alert `message`). The text is re-validated on OK. The watcher/UIAction is removed on close. The Dart pre-check is `checkTextInputRules`, shared with `FakeNativeUI`. Tests: Swift +6 (41), Kotlin +7 (50), Dart +7 (29), kit +1 (7), integration +1 (13/13 iOS, 13/13 Android). MCP: iOS (Maestro) and Android (mobile MCP): OK disabled → "ab" shows "At least 3 characters" → "AB1" enables OK → result AB1. Fix: plain-Activity text input now dismisses on confirm.

## Planned (next)

- [ ] KMP support: `nativeuikit-kmp` module
  - `commonMain`: suspend API matching Flutter's (cancel → `null`).
  - `androidMain`: delegates to the `io.github.thesua7.nativeuikit` library.
  - `iosMain`: a small `@objc` wrapper over `NativeUIKit`, because Kotlin/Native can only call Objective-C-compatible APIs.
  - A `rememberNativeUI()` helper for Compose Multiplatform.
  - All logic stays in the native cores.
  - Requested 2026-12-20.

- [x] Prod-ready pass v2 (merged plan, agreed 2026-12-22). Every item is in scope.
  Defaults: UI gone → result `null`; lengths in graphemes; HUD timeout 30 s, grace 300 ms, min 500 ms;
  modal arriving under a HUD → HUD drops below; action toast 10 s (until interaction with a screen reader);
  first error on submit then live; toast position iOS top / Android bottom.
  - Phase 0 lifecycle: [x] 1 iOS watchdog for externally dismissed / never-presented modals · [x] 2 plain Activity config change completes `null` · [x] 3 process-death docs · [x] 4 unsupported platforms → `unsupported` · [x] 5 per-call cancel token
  - Phase 1 text input: [x] 6 grapheme lengths · [x] 7 IME-safe truncation · [x] 8 validate on submit then live · [x] 9 iOS error line (keep message) · [x] 10 Android IME Done submits · [x] 11 locale decimal normalised to `.` · [x] 12 iOS digit filter · [x] 13 `contentType` autofill · [x] 14 iOS secure masking docs · [x] 15 iOS counter · [x] 16 Android no error after rotation · [x] 17 iOS regex full match · [x] 18 `label` param
  - Phase 2 toast: [x] 19 Android insets · [x] 20 position / bottomOffset · [x] 21 queue option · [x] 22 action toast 10 s / a11y persistent · [x] 23 Android style colours + AA · [x] 24 Reduce Motion
  - Phase 3 HUD: [x] 25 timeout · [x] 26 grace + min time · [x] 27 in-place update · [x] 28 HUD below modals · [x] 29 back / cancellable · [x] 30 rebind leak
  - Phase 4 modals: [x] 31 predictive back · [x] 32 picker dirty swipe-down · [x] 33 picker height · [x] 34 skip overlay windows · [x] 35 locale suffix + DST · [x] 36 audit action sheet / menu / share
  - Phase 5: [x] 37 edge-to-edge / landscape / tablets (iPad + Android landscape/dark run; no foldable AVD) · [x] 38 localization (9 languages) · [x] 39 RTL: relative drawables + physical insets checked, status icons not mirrored; Arabic screenshots for 9 components on both platforms (tool/rtl_screenshots.sh)
  - Phase 6: [x] 40 R8 · [x] 41 vendored podspec · [~] 42 0.2.0 + CHANGELOG + RELEASING.md done; tag/publish wait for owner OK
  - Phase 7: [x] 43 unit tests + FakeNativeUI · [x] 44 CI integration + hang regressions · [x] 45 device matrix · [~] 46 README platform table + notes done; screenshots not refreshed
  - Results (2026-12-22): Dart plugin 34 tests, test kit 8, Android core 62 (ktlint/detekt clean), iOS core 50 on
    simulator / 26 on macOS (SwiftLint strict clean), integration 22/22 on iPhone, iPad, Android portrait and
    landscape+dark. Release APK (R8) and CocoaPods typecheck of the vendored core pass.

## Open issues
- none

## MCP checks done
- Alert: iOS (iPhone 18 Pro) native UIAlertController seen in hierarchy; Delete → `alert → 1`, Cancel → `alert → null`. Android (Pixel 10 Pro): Material dialog (alertTitle, Cancel/Delete) in tree; queued 2nd alert opened after the 1st closed; Cancel → `alert → null`.

- Batch A (iOS): action sheet popover seen (Share/Duplicate/Delete) → Duplicate = 1, outside tap = null; text input field focused with initial text/hint, typed → "Holiday Trip"; secure PIN field → Cancel = null; edit menu above the row → Paste = 1, outside tap = null.
- Batch A (Android): Material bottom sheet (title/message/rows/Cancel) → Delete = 2; TextInputLayout (counter 7/20) → "Holiday Trip"; secure dialog window has `fl=… SECURE …` (dumpsys); PopupMenu below the row → Copy = 0, BACK = null.

- Batch B (iOS): graphical date sheet with past days disabled → 25 Dec; 24h wheel 09:30 → 10:30; 12h wheel 6:45 PM, swipe-down → null; range form, End popover disables days before Start → 20–27 Dec.
- Batch B (Android): MaterialDatePicker (title, past disabled) → select 24, rotate to landscape (selection kept), OK → 24 Dec delivered; MaterialTimePicker 24h (keyboard mode because an a11y service is on) → 21:30; 12h clock face AM/PM → 06:45; full-screen range picker → 24 Dec–2 Jan.

- Batch C (iOS): share sheet with link preview → Copy = `com.apple.UIKit.activity.CopyToPasteboard`; file share shows Save to Files, swipe-down = null; error banner + Retry → true (after the hit-region fix), toast visible while tapping list rows below (pass-through works); HUD dim + spinner + "Saving", hidden after 2 s; StoreKit prompt shown → true.
- Batch C (Android): chooser with text preview, BACK → null; file chooser shows "Sharing 1 file · native_ui_kit.txt" via FileProvider; Snackbar "Upload failed" + Retry; HUD dialog with progress + "Saving"; haptic played; review → true.

- M4: integration tests (`alert_test` + `components_test`, 16 total) pass on iPhone 18 Pro and emulator-5554: every modal → dismissAll = null, invalid input codes, reject/replace/queue policies, toast replace, HUD + haptics + themed call. iOS dark + accessibility XXL Dynamic Type alert/text input readable (system stacks buttons, alert scrolls with keyboard). iPad: action sheet and share are popovers anchored to the tapped row; outside tap = null. Android font scale 1.5 dialog scales.
- Resolved: Android RTL verified on device with a per-app Arabic locale (example app only, reverted); action sheet + date picker mirror. Earlier blocked attempt: forcing RTL on the shared emulator (`settings put global debug.force_rtl`, `setprop debug.force_rtl`) had no effect without a reboot → covered by Robolectric `ar-ldrtl` instead. iOS RTL is system-handled by UIKit/SwiftUI and follows the host app's localizations.

## Test counts (latest)
- Swift: 35/35 on iOS simulator
- Android: 43/43 (JUnit + Robolectric)
- Dart: 22/22 unit; integration (alert_test) 4/4 on iPhone 18 Pro and 4/4 on emulator-5554
