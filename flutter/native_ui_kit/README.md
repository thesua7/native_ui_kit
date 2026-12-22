# native_ui_kit

**Real system UI for Flutter, from a native core you can also use without Flutter.**

`native_ui_kit` shows the platform's own alerts, action sheets, menus, pickers, share sheet,
toasts, loading HUD, haptics and review prompt. Nothing is redrawn in Flutter: on iOS you get
`UIAlertController`, `UIMenu`, `UIDatePicker` and `UIActivityViewController`; on Android you get
Material 3 `MaterialAlertDialog`, `BottomSheetDialog`, `MaterialDatePicker`, `MaterialTimePicker`,
the system share chooser and `Snackbar`.

Why it is different:

- **A standalone native core.** All the UI logic is in a Swift package (`NativeUIKit`) and an
  Android library (`io.github.thesua7.nativeuikit`). The Flutter plugin is a thin
  [Pigeon](https://pub.dev/packages/pigeon) bridge, so UIKit, SwiftUI, Views and Compose apps can
  use the same code.
- **Calls finish cleanly.** Cancel returns `null` and never throws. Each callback fires exactly
  once, even across rotation, process recreation and engine detach.
- **One modal at a time.** Choose to queue, replace or reject a modal that arrives while another
  is showing.
- **Inherits your theme.** It needs no setup and never mutates the host theme. You can set a
  brand tint with `configure()` or per call.
- **Testable.** `native_ui_kit_test` gives you a scriptable `FakeNativeUI`, so widget tests need
  no device.
- **Accessible.** Supports VoiceOver and TalkBack, Dynamic Type and font scale, dark mode, RTL and
  iPad popovers.
- **Small footprint.** No network, analytics, persistence or logging of user input. No Android
  permissions. No reflection or private APIs.

| | iOS light | iOS dark | Android light | Android dark |
|---|---|---|---|---|
| Alert | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/alert_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/alert_dark.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/alert_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/alert_dark.png" width="150"> |
| Action sheet | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/action_sheet_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/action_sheet_dark.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/action_sheet_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/action_sheet_dark.png" width="150"> |
| Date picker | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/date_picker_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/date_picker_dark.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/date_picker_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/date_picker_dark.png" width="150"> |
| Toast | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/toast_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/toast_dark.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/toast_light.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/toast_dark.png" width="150"> |

Right-to-left (Arabic). The system mirrors the layout; the default button titles are translated.

| | iOS | Android |
|---|---|---|
| Alert | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/alert_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/alert_rtl.png" width="150"> |
| Action sheet | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/action_sheet_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/action_sheet_rtl.png" width="150"> |
| Text input | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/text_input_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/text_input_rtl.png" width="150"> |
| Date picker | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/date_picker_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/date_picker_rtl.png" width="150"> |
| Toast | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/toast_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/toast_rtl.png" width="150"> |
| Loading | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/ios/loading_rtl.png" width="150"> | <img src="https://raw.githubusercontent.com/thesua7/native_ui_kit/main/docs/screenshots/android/loading_rtl.png" width="150"> |

Every component is screenshotted in [`docs/screenshots`](https://github.com/thesua7/native_ui_kit/tree/main/docs/screenshots).

## Components

| Component | Dart API | Result |
|---|---|---|
| Alert (1–n buttons, destructive, cancel) | `NativeUI.alert` | tapped index |
| Action sheet (iPad popover at an anchor) | `NativeUI.actionSheet` | chosen index |
| Text input (keyboard type, secure, max length, validation) | `NativeUI.textInput` | text |
| Context menu anchored to a rect | `NativeUI.contextMenu` | chosen index |
| Date / time / date range picker | `NativeUI.datePicker`, `timePicker`, `dateRangePicker` | `DateTime`, `TimeOfDay`, `DateTimeRange` |
| Share text, links and files | `NativeUI.share` | chosen target, if the OS reports it |
| Toast with an optional action | `NativeUI.toast` | `true` if the action was tapped |
| Loading HUD | `NativeUI.showLoading` / `hideLoading` | — |
| Haptics | `NativeUI.haptic` | — |
| In-app review | `NativeUI.requestReview` | whether the flow ran |

For all of them, `null` means the user cancelled.

## Install

### Flutter

```yaml
dependencies:
  native_ui_kit: ^0.2.0

dev_dependencies:
  native_ui_kit_test: ^0.2.0
```

Requirements: iOS 15+ and Android API 24+. The iOS side supports Swift Package Manager (the
default in current Flutter) and CocoaPods.

### Swift Package Manager (native iOS apps)

```swift
.package(url: "https://github.com/thesua7/native_ui_kit.git", from: "0.2.0")
// target dependency: .product(name: "NativeUIKit", package: "native_ui_kit")
```

### Gradle (native Android apps)

```kotlin
dependencies {
    implementation("io.github.thesua7:nativeuikit:0.2.0")
}
```

Until an artifact is published, include `native/android/nativeuikit` as a source module.

## Use

### Flutter

```dart
import 'package:native_ui_kit/native_ui_kit.dart';

final choice = await NativeUI.alert(
  title: 'Delete photo?',
  message: 'This cannot be undone.',
  actions: const [
    DialogAction('Cancel', style: ActionStyle.cancel),
    DialogAction('Delete', style: ActionStyle.destructive),
  ],
);
if (choice == 1) { /* delete */ }

final day = await NativeUI.datePicker(firstDate: DateTime.now());
final name = await NativeUI.textInput(title: 'Rename', initialText: 'Holiday', maxLength: 20);
final undo = await NativeUI.toast('Deleted', actionTitle: 'Undo');
```

Anchor sheets and menus to the widget that opened them, so iPad popovers point at it:

```dart
final box = context.findRenderObject()! as RenderBox;
final anchor = box.localToGlobal(Offset.zero) & box.size;
await NativeUI.actionSheet(items: items, anchor: anchor);
```

### Swift

```swift
import NativeUIKit

let ui = NativeUI()   // presents from the foreground scene
let index = try await ui.alert(AlertRequest(
    title: "Delete photo?",
    actions: [DialogAction(title: "Cancel", style: .cancel),
              DialogAction(title: "Delete", style: .destructive)]
))
```

### Kotlin

```kotlin
val activities = WeakActivityProvider().apply { attach(activity) } // detach() in onDestroy
val ui = NativeUI(activities)
ui.alert(AlertRequest("Delete photo?", actions = listOf(
    DialogAction("Cancel", ActionStyle.CANCEL),
    DialogAction("Delete", ActionStyle.DESTRUCTIVE),
))) { result -> if (result is NativeUIResult.Success && result.value == 1) delete() }
```

Dialogs use `DialogFragment` and the Fragment Result API, so the host must be a
`FragmentActivity` (for example `FlutterFragmentActivity` or `AppCompatActivity`). A plain
`Activity` gets an `unsupported` error.

## Text input validation

Validation runs natively on every keystroke, with no Flutter round-trip:

```dart
final code = await NativeUI.textInput(
  title: 'Promo code',
  maxLength: 10,
  required: true,
  requiredError: 'Enter a code',
  minLength: 3,
  minLengthError: 'At least 3 characters',
  pattern: '[A-Z0-9]+',
  patternError: 'Capital letters and digits only',
);
```

- **Order.** Rules are checked as `required`, then `minLength`, then `pattern`. Whitespace-only
  text counts as empty. If `required` is `false`, empty text is valid.
- **Pattern.** `pattern` must match the whole text. It uses ICU regex syntax on iOS and Java on
  Android. It is compiled once when the dialog opens.
- **Timing.** The first error appears after an 800 ms typing pause or a submit attempt, never on
  the first keystroke, then updates live. On Android it shows in the `TextInputLayout` error; on
  iOS under the alert's message, in a reserved line so the alert does not jump.
- **Submit.** On Android OK stays enabled: an invalid submit shows the error and keeps the dialog
  open. iOS alerts close on any button tap, so there OK is disabled while the text is invalid.
- **Length.** `maxLength` and `minLength` count what users see: an emoji or a Bengali conjunct is
  one. The count follows the OS's Unicode version, so a brand-new emoji can count as two on an
  older OS. Text being composed by an IME is never cut, and a counter appears near the limit.
- **Keyboards.** `number` and `decimal` filter pasted text; the result uses ASCII digits and `.` as
  the decimal separator whatever the locale. `contentType` turns on AutoFill / autofill.
- **Result.** Cancel always works. The text is returned as typed, apart from that digit
  normalisation.
- **Invalid rules.** These throw `invalid_argument` before anything is shown:
  - a bad regex
  - a negative `minLength`
  - `minLength` greater than `maxLength`
  - `required` without `requiredError`

## Theming

With no setup, native UI follows the system and the host app (accent colour, dark mode). To match
your Flutter theme, or to brand a single call:

```dart
NativeUI.configure(NativeUITheme.fromFlutter(Theme.of(context)));
await NativeUI.alert(title: 'Hi', theme: const NativeUITheme(tintColor: Color(0xFFFF6D00)));
```

On Android, hosts without a Material 3 theme get a scoped M3 overlay for the dialogs. The host
theme is never changed.

## Presentation policy

```dart
NativeUI.configure(theme, policy: PresentationPolicy.queue);   // default: wait in line
NativeUI.configure(theme, policy: PresentationPolicy.replace); // close the current one (it returns null)
NativeUI.configure(theme, policy: PresentationPolicy.reject);  // the new call throws `busy`
await NativeUI.dismissAll(); // close everything; pending calls return null
```

## Errors

Invalid input and unusable states throw `NativeUIException` with a `code`:

| Code | Meaning |
|---|---|
| `invalid_argument` | The request is invalid, such as an empty menu or `firstDate` after `lastDate`. |
| `no_presenter` | There is no foreground activity, window or view controller. |
| `app_in_background` | The app is not in the foreground. |
| `busy` | The `reject` policy is on and a modal is showing. |
| `unsupported` | The host cannot show this, such as a plain `Activity` on Android. |

Cancelling is never an error.

## Closing from Dart

Pass a `NativeUICancelToken` to close a dialog, sheet or picker when its screen goes away; the
call then returns `null`. One token can cover many calls.

```dart
final token = NativeUICancelToken();
// in dispose(): token.cancel();
final index = await NativeUI.alert(title: 'Retry?', cancelToken: token);
```

## Platform support and notes

| | iOS 15+ | Android 7+ (API 24) | Web, desktop |
|---|---|---|---|
| Dialogs, sheets, pickers, share | ✓ | ✓ | throws `unsupported` |
| Toast, loading HUD | ✓ | ✓ | toast throws; `hideLoading` no-op |
| Haptics, review | ✓ | ✓ | haptic no-op; review throws |

- **Host activity.** Use `FlutterFragmentActivity` on Android. With a plain `FlutterActivity`,
  dialogs work but do not survive rotation; pickers need a `FragmentActivity`.
- **Process death.** A dialog cannot outlive its process. If Android kills the app in the
  background, the pending call is gone with the Dart isolate; nothing is restored.
- **Predictive back.** Set `android:enableOnBackInvokedCallback="true"` in the manifest for the
  Android 14+ back animation; back cancels dialogs and sheets either way.
- **Secure text.** `secure: true` hides the text on both platforms. iOS has no equivalent of
  Android's `FLAG_SECURE`, so the alert can appear in screenshots and the app switcher.
- **Languages.** Default button titles ship in English, Bengali, Arabic, Spanish, French, German,
  Hindi, Japanese and Chinese (Simplified). On iOS the app must list its languages
  (`CFBundleLocalizations` in `Info.plist`) for them to be used. RTL layouts are mirrored by the
  system.
- **Accessibility.** Toast and loading changes are announced. With VoiceOver or TalkBack on, a
  toast with an action stays until it is used or dismissed. Reduce Motion is respected.
- **Loading timeout.** The HUD closes on its own after 30 s by default so a missed `hideLoading`
  never locks the app; pass `timeout: null` to turn this off.

## Testing

```dart
import 'package:native_ui_kit_test/native_ui_kit_test.dart';

testWidgets('deletes after confirming', (tester) async {
  final fake = FakeNativeUI()..install();
  addTearDown(fake.uninstall);
  fake.whenAlert((call) => 1);

  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('Delete'));
  await tester.pumpAndSettle();

  fake.verifyShown<AlertCall>((call) => call.title == 'Delete photo?');
});
```

`whenAnyCancel()` answers every modal with `null`, and `whenError<C>(code)` simulates failures.
`calls` and `callsOf<C>()` list everything that was shown.

## Repository layout

```
native/ios/NativeUIKit     Swift package: core + XCTest
native/android/nativeuikit Android library: core + JUnit/Robolectric
flutter/native_ui_kit      Flutter plugin (Pigeon bridge) + example app + integration tests
flutter/native_ui_kit_test FakeNativeUI test kit
```

## License

MIT — see [LICENSE](https://github.com/thesua7/native_ui_kit/blob/main/LICENSE).
