import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit_test/native_ui_kit_test.dart';

/// A tiny screen that uses native UI, as an app would.
class _DeleteButton extends StatefulWidget {
  const new();

  @override
  State<_DeleteButton> createState() => _DeleteButtonState();
}

class _DeleteButtonState extends State<_DeleteButton> {
  String _status = 'idle';

  Future<void> _delete() async {
    final choice = await NativeUI.alert(
      title: 'Delete photo?',
      actions: const [
        DialogAction('Cancel', style: ActionStyle.cancel),
        DialogAction('Delete', style: ActionStyle.destructive),
      ],
    );
    if (choice != 1) return;
    await NativeUI.showLoading(message: 'Deleting');
    await NativeUI.hideLoading();
    await NativeUI.haptic(NativeHaptic.success);
    final undo = await NativeUI.toast('Deleted', actionTitle: 'Undo');
    setState(() => _status = undo ? 'restored' : 'deleted');
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Column(
      children: [
        TextButton(onPressed: _delete, child: const Text('Delete')),
        Text(_status),
      ],
    ),
  );
}

void main() {
  late FakeNativeUI fake;

  setUp(() {
    fake = FakeNativeUI()..install();
    addTearDown(fake.uninstall);
  });

  testWidgets('drives a delete flow end to end', (tester) async {
    fake
      ..whenAlert((call) => 1)
      ..whenToast((call) => call.actionTitle == 'Undo');
    await tester.pumpWidget(const _DeleteButton());
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('restored'), findsOneWidget);
    final alert = fake.verifyShown<AlertCall>(
      (call) => call.title == 'Delete photo?',
    );
    expect(alert.actions.last.style, ActionStyle.destructive);
    expect(fake.callsOf<HapticCall>().single.type, NativeHaptic.success);
    expect(fake.isLoading, isFalse);
    expect(fake.calls.map((c) => c.runtimeType), [
      AlertCall,
      ShowLoadingCall,
      HideLoadingCall,
      HapticCall,
      ToastCall,
    ]);
  });

  testWidgets('cancel leaves the screen unchanged', (tester) async {
    fake.whenAnyCancel();
    await tester.pumpWidget(const _DeleteButton());
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('idle'), findsOneWidget);
    fake
      ..verifyShown<AlertCall>()
      ..verifyNotShown<ToastCall>();
  });

  test('pickers and sheets return stubbed answers', () async {
    fake
      ..whenActionSheet((call) => call.items.length - 1)
      ..whenDatePicker((call) => call.firstDate)
      ..whenTimePicker((_) => const TimeOfDay(hour: 7, minute: 15))
      ..whenDateRangePicker(
        (_) => DateTimeRange(start: DateTime(2026), end: DateTime(2026, 1, 3)),
      )
      ..whenTextInput((call) => '${call.initialText}!')
      ..whenShare((_) => 'com.example.mail');

    expect(
      await NativeUI.actionSheet(
        items: const [NativeMenuItem('A'), NativeMenuItem('B')],
      ),
      1,
    );
    expect(
      await NativeUI.datePicker(firstDate: DateTime(2030, 5, 6)),
      DateTime(2030, 5, 6),
    );
    expect(await NativeUI.timePicker(), const TimeOfDay(hour: 7, minute: 15));
    expect((await NativeUI.dateRangePicker())?.duration.inDays, 2);
    expect(await NativeUI.textInput(initialText: 'hi'), 'hi!');
    expect(await NativeUI.share(text: 'x'), 'com.example.mail');
    expect(await NativeUI.requestReview(), isTrue);
  });

  test('unstubbed modal calls throw a helpful StateError', () async {
    await expectLater(
      NativeUI.datePicker(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('whenDatePicker'),
        ),
      ),
    );
  });

  test('whenError makes calls fail with the given code', () async {
    fake.whenError<AlertCall>(NativeUIErrorCode.busy);
    await expectLater(
      NativeUI.alert(title: 'x'),
      throwsA(
        isA<NativeUIException>().having(
          (e) => e.code,
          'code',
          NativeUIErrorCode.busy,
        ),
      ),
    );
  });

  test('verifyShown fails when nothing matched', () async {
    fake.whenAnyCancel();
    await NativeUI.alert(title: 'Other');
    expect(
      () => fake.verifyShown<AlertCall>((call) => call.title == 'Missing'),
      throwsA(isA<TestFailure>()),
    );
    fake.reset();
    expect(fake.calls, isEmpty);
  });

  test('records text input rules and rejects invalid ones', () async {
    fake.whenTextInput((call) => call.required ? 'ok' : null);
    expect(
      await NativeUI.textInput(
        title: 'Name',
        required: true,
        requiredError: 'Required',
        minLength: 2,
        pattern: '[a-z]+',
      ),
      'ok',
    );
    final call = fake.verifyShown<TextInputCall>();
    expect(
      [call.requiredError, call.minLength, call.pattern],
      ['Required', 2, '[a-z]+'],
    );
    await expectLater(
      NativeUI.textInput(title: 'Name', required: true),
      throwsA(isA<NativeUIException>()),
    );
    expect(fake.callsOf<TextInputCall>(), hasLength(1));
  });

  test('records new options, honours cancel tokens and ends loading', () async {
    fake.whenAlert((_) => 0);
    final token = NativeUICancelToken()..cancel();
    expect(await NativeUI.alert(title: 'Gone', cancelToken: token), isNull);
    fake.verifyNotShown<AlertCall>();

    await NativeUI.toast(
      'Hi',
      position: NativeToastPosition.bottom,
      queue: true,
    );
    final toast = fake.verifyShown<ToastCall>();
    expect([toast.position, toast.queue], [NativeToastPosition.bottom, true]);

    final ends = <NativeLoadingEnd>[];
    await NativeUI.showLoading(cancellable: true, onEnd: ends.add);
    expect(fake.isLoading, isTrue);
    fake.endLoading(NativeLoadingEnd.cancelled);
    expect(ends, [NativeLoadingEnd.cancelled]);
    expect(fake.isLoading, isFalse);
  });
}
