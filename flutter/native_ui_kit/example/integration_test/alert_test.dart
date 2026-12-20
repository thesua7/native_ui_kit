import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle() => Future<void>.delayed(const Duration(seconds: 1));

  testWidgets('alert is shown natively and dismissAll returns null', (
    tester,
  ) async {
    final pending = NativeUI.alert(title: 'Integration', message: 'Hello');
    await settle();
    await NativeUI.dismissAll();
    expect(await pending, isNull);
  });

  testWidgets('invalid alert throws invalid_argument', (tester) async {
    await expectLater(
      NativeUI.alert(),
      throwsA(
        isA<NativeUIException>().having(
          (e) => e.code,
          'code',
          NativeUIErrorCode.invalidArgument,
        ),
      ),
    );
  });

  testWidgets('reject policy throws busy while a modal is visible', (
    tester,
  ) async {
    await NativeUI.configure(
      const NativeUITheme(),
      policy: PresentationPolicy.reject,
    );
    final first = NativeUI.alert(title: 'First');
    await settle();
    await expectLater(
      NativeUI.alert(title: 'Second'),
      throwsA(
        isA<NativeUIException>().having(
          (e) => e.code,
          'code',
          NativeUIErrorCode.busy,
        ),
      ),
    );
    await NativeUI.dismissAll();
    expect(await first, isNull);
    await NativeUI.configure(const NativeUITheme());
  });

  testWidgets('queue policy shows alerts one after another', (tester) async {
    final first = NativeUI.alert(title: 'One');
    final second = NativeUI.alert(title: 'Two');
    await settle();
    await NativeUI.dismissAll();
    expect(await Future.wait([first, second]), [null, null]);
  });
}
