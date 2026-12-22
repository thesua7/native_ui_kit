import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

/// Regressions for the 0.2.0 hardening: nothing may hang, and every new
/// option must reach the platform.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle() => Future<void>.delayed(const Duration(seconds: 1));

  setUp(NativeUI.dismissAll);

  testWidgets('cancel token closes only its own modal', (tester) async {
    await NativeUI.configure(const NativeUITheme());
    final token = NativeUICancelToken();
    final first = NativeUI.alert(title: 'First', cancelToken: token);
    final second = NativeUI.alert(title: 'Second');
    await settle();
    token.cancel();
    expect(
      await first.timeout(const Duration(seconds: 5)),
      isNull,
      reason: 'A cancelled request must complete, not hang',
    );
    await settle();
    await NativeUI.dismissAll();
    expect(await second.timeout(const Duration(seconds: 5)), isNull);
  });

  testWidgets('text input takes a label and a content type', (tester) async {
    final email = NativeUI.textInput(
      title: 'Email',
      label: 'Email',
      contentType: NativeContentType.email,
      keyboard: NativeKeyboardType.email,
    );
    await settle();
    await NativeUI.dismissAll();
    expect(await email, isNull);
  });

  testWidgets('queued toasts wait for each other', (tester) async {
    final first = NativeUI.toast('One', position: NativeToastPosition.bottom);
    final second = NativeUI.toast('Two', queue: true, offset: 16);
    await settle();
    await NativeUI.dismissAll();
    expect(await first, isFalse);
    expect(await second, isFalse, reason: 'dismissAll drops the queue');
  });

  testWidgets('loading HUD times out on its own and reports it', (
    tester,
  ) async {
    final ends = <NativeLoadingEnd>[];
    await NativeUI.showLoading(
      message: 'Slow',
      timeout: const Duration(seconds: 2),
      onEnd: ends.add,
    );
    await Future<void>.delayed(const Duration(seconds: 4));
    expect(ends, [NativeLoadingEnd.timedOut]);
    // The app is usable again: a modal can show and close.
    final alert = NativeUI.alert(title: 'After');
    await settle();
    await NativeUI.dismissAll();
    expect(await alert, isNull);
  });

  testWidgets('loading steps aside for a modal and hides afterwards', (
    tester,
  ) async {
    await NativeUI.showLoading(message: 'Busy', cancellable: true);
    final alert = NativeUI.alert(title: 'Over the HUD');
    await settle();
    await NativeUI.dismissAll();
    expect(await alert, isNull);
    await NativeUI.hideLoading();
  });
}
