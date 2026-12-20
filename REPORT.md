# native_ui_kit — final report

## Result

- Truly native UI for Flutter on a standalone core:
  - Swift package `NativeUIKit`.
  - Android library `io.github.thesua7.nativeuikit`.
  - Thin Pigeon plugin `native_ui_kit`.
  - Test kit `native_ui_kit_test`.
- All work is in local git commits. Nothing was pushed or published, and no accounts were created.

| Milestone | Status | Commit |
|---|---|---|
| M1 Skeleton | done | 63853ae |
| M2 Pigeon + alert | done | 6943f4e |
| M3 Components 2–12 | done | bff4066, ea5e648, 006353d |
| M4 Theming, policy, lifecycle hardening | done | ec42046 |
| M5 Test kit (`FakeNativeUI`) | done | 69dabde |
| M6 CI, README, docs, podspecs, screenshots | done | 8eb9590 |
| M7 Hijri picker (optional) | skipped by user request | — |

## Components

- Alert
- Action sheet (iPad popover)
- Text input (secure, keyboard type, max length)
- Anchored context menu
- Date, time and date range pickers
- Share (text, link, files)
- Toast with an action
- Loading HUD
- Haptics
- In-app review
- Text input validation (`required`, `minLength`, `pattern`), added after M6

## Verification

| Check | Result |
|---|---|
| XCTest (NativeUIKit) | 41/41 |
| JUnit + Robolectric (nativeuikit) | 50/50 (rotation, engine detach, RTL `ar-ldrtl`, non-M3 host) |
| Dart unit tests (plugin) | 29/29 |
| Dart unit tests (test kit) | 7/7 |
| Integration tests (17) | 17/17 on iPhone 18 Pro sim; 17/17 on Pixel emulator (components suite rerun after validation: 13/13 on each) |
| `flutter build ios --simulator --no-codesign` | ok |
| `flutter build apk --debug` | ok |
| `swift build` (core + root manifest) | ok |
| `./gradlew :nativeuikit:test` | ok |
| very_good_analysis | no issues |
| ktlint + detekt | clean |
| SwiftLint `--strict` | clean |

**Manual MCP checks**

- Every component was checked on iPhone and Android. The action sheet and share were also checked on iPad, where they show as popovers anchored to the row.
- Dark mode, accessibility XXL Dynamic Type and Android font scale 1.5 were checked.

**Screenshots**

- Light and dark screenshots of 10 components on both platforms are in `docs/screenshots/<platform>/<component>_<mode>.png`.

**Validation check (MCP)**

- iPhone and Android: OK starts disabled. Typing "ab" shows "At least 3 characters". Typing "AB1" clears the error and enables OK. The result is `AB1`.

## Key decisions

- **Android dialogs:** DialogFragment + Fragment Result API. Each pending dialog weakly remembers its activity, so `cancelAll()` still closes it after engine detach.
- **Android picker theme:** non-M3 hosts get scoped M3 picker themes. The host theme is never mutated.
- **iOS toast:** the toast window only accepts touches inside the toast, so the app stays usable while it shows.
- **Android permissions:** none, not even VIBRATE, because haptics use `performHapticFeedback`.
- **Share on Android:** files are shared through a library FileProvider. Files outside the cache and files dirs are copied to the cache first.
- **Text validation:** rules live in the native cores (`TextInputValidator`), and the regex is compiled once per dialog. Dart pre-checks the non-regex rules with `checkTextInputRules`, which `FakeNativeUI` also uses. Regex syntax is platform-specific (ICU on iOS, Java on Android) and is only checked natively.
- **Test kit:** the monorepo uses `pubspec_overrides.yaml`. The published pubspec depends on `native_ui_kit: ^0.1.0`.

## Blocked / notes

- Android RTL: verified on the emulator using a per-app Arabic locale (`cmd locale set-app-locales`, example app only, reverted afterwards). The action sheet and `MaterialDatePicker` mirror correctly. It is also covered by a Robolectric `ar-ldrtl` test. The host app needs `android:supportsRtl="true"`.
- The Maestro Android driver did not start (port 7001), so Android checks used the mobile MCP and adb instead.
- SwiftLint was installed locally with Homebrew so the lint could run.
- The example app was rebuilt and reinstalled on the iPhone simulator and the emulator (Hijri row gone).
- Emulator settings (font scale, RTL, dark mode) were restored after the checks.
