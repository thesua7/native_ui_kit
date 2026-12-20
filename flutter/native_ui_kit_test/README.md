# native_ui_kit_test

Test helpers for [native_ui_kit](https://pub.dev/packages/native_ui_kit). `FakeNativeUI` replaces
the platform implementation, records every call and answers it the way you script it. Widget
tests then drive native dialogs, pickers and toasts without a device.

```dart
import 'package:native_ui_kit_test/native_ui_kit_test.dart';

late FakeNativeUI fake;

setUp(() {
  fake = FakeNativeUI()..install();
  addTearDown(fake.uninstall);
});

testWidgets('picks a date', (tester) async {
  fake.whenDatePicker((call) => DateTime(2027, 1, 15));
  // ... pump and tap ...
  fake.verifyShown<DatePickerCall>((call) => call.firstDate != null);
});
```

| API | What it does |
|---|---|
| `whenAlert`, `whenActionSheet`, `whenTextInput`, `whenContextMenu`, `whenDatePicker`, `whenTimePicker`, `whenDateRangePicker`, `whenShare`, `whenToast`, `whenReview` | Script the answer. The callback gets the typed call and may return a `Future`. |
| `whenAnyCancel()` | Answers every modal without its own stub with `null`. |
| `whenError<C>(code)` | Calls of type `C` throw `NativeUIException(code)`. |
| `calls`, `callsOf<C>()` | The recorded calls, oldest first. |
| `verifyShown<C>([where])`, `verifyNotShown<C>([where])` | Assert on what was shown. |
| `isLoading` | Whether a loading HUD is currently showing. |

An unstubbed modal call throws a `StateError` that names the stub to add. Toasts answer `false`
and review answers `true` unless you stub them.
