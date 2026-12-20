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

Every component is screenshotted in [`docs/screenshots`](https://github.com/thesua7/native_ui_kit/tree/main/docs/screenshots).

## Components

| Component | Dart API | Result |
|---|---|---|
| Alert (1–n buttons, destructive, cancel) | `NativeUI.alert` | tapped index |
| Action sheet (iPad popover at an anchor) | `NativeUI.actionSheet` | chosen index |
| Text input (keyboard type, secure, max length) | `NativeUI.textInput` | text |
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
  native_ui_kit: ^0.1.0

dev_dependencies:
  native_ui_kit_test: ^0.1.0
```

Requirements: iOS 15+ and Android API 24+. The iOS side supports Swift Package Manager (the
default in current Flutter) and CocoaPods.

### Swift Package Manager (native iOS apps)

```swift
.package(url: "https://github.com/thesua7/native_ui_kit.git", from: "0.1.0")
// target dependency: .product(name: "NativeUIKit", package: "native_ui_kit")
```

### Gradle (native Android apps)

```kotlin
dependencies {
    implementation("io.github.thesua7:nativeuikit:0.1.0")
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
