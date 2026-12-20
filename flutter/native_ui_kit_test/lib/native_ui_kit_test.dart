/// Test helpers for `native_ui_kit`.
///
/// ```dart
/// final fake = FakeNativeUI()..install();
/// addTearDown(fake.uninstall);
/// fake.whenAlert((call) => 1);
/// await tester.tap(find.text('Delete'));
/// fake.verifyShown<AlertCall>((call) => call.title == 'Delete photo?');
/// ```
library;

export 'src/calls.dart';
export 'src/fake_native_ui.dart';
