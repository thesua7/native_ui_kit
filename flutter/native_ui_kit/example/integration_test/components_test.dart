import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle() => Future<void>.delayed(const Duration(seconds: 1));

  Matcher throwsCode(NativeUIErrorCode code) =>
      throwsA(isA<NativeUIException>().having((e) => e.code, 'code', code));

  setUp(() async {
    await NativeUI.dismissAll();
    await NativeUI.configure(const NativeUITheme());
  });

  final modals = <String, Future<Object?> Function()>{
    'actionSheet': () => NativeUI.actionSheet(
      items: const [NativeMenuItem('One'), NativeMenuItem('Two')],
    ),
    'textInput': () => NativeUI.textInput(title: 'Name'),
    'contextMenu': () => NativeUI.contextMenu(
      items: const [NativeMenuItem('Copy')],
      anchor: const Rect.fromLTWH(20, 200, 100, 44),
    ),
    'datePicker': NativeUI.datePicker,
    'timePicker': NativeUI.timePicker,
    'dateRangePicker': NativeUI.dateRangePicker,
    'share': () => NativeUI.share(text: 'Integration'),
  };

  for (final entry in modals.entries) {
    testWidgets('${entry.key} is shown and dismissAll returns null', (
      tester,
    ) async {
      final pending = entry.value();
      await settle();
      await NativeUI.dismissAll();
      expect(await pending, isNull);
    });
  }

  testWidgets('invalid requests throw invalid_argument', (tester) async {
    const code = NativeUIErrorCode.invalidArgument;
    await expectLater(NativeUI.actionSheet(items: const []), throwsCode(code));
    await expectLater(
      NativeUI.datePicker(firstDate: DateTime(2030), lastDate: DateTime(2020)),
      throwsCode(code),
    );
    await expectLater(
      NativeUI.timePicker(initialTime: const TimeOfDay(hour: 25, minute: 0)),
      throwsCode(code),
    );
    await expectLater(NativeUI.share(), throwsCode(code));
    await expectLater(
      NativeUI.share(files: ['${Directory.systemTemp.path}/missing.bin']),
      throwsCode(code),
    );
    await expectLater(NativeUI.toast(' '), throwsCode(code));
  });

  testWidgets('validated text input: native rejects a bad regex, '
      'valid rules show and dismissAll returns null', (tester) async {
    await expectLater(
      NativeUI.textInput(title: 'Code', pattern: '(['),
      throwsCode(NativeUIErrorCode.invalidArgument),
    );
    final pending = NativeUI.textInput(
      title: 'Code',
      required: true,
      requiredError: 'Enter a code',
      minLength: 3,
      minLengthError: 'At least 3',
      pattern: '[A-Z0-9]+',
      patternError: 'Letters and digits only',
    );
    await settle();
    await NativeUI.dismissAll();
    expect(await pending, isNull);
  });

  testWidgets('replace policy cancels the visible modal', (tester) async {
    await NativeUI.configure(
      const NativeUITheme(),
      policy: PresentationPolicy.replace,
    );
    final first = NativeUI.alert(title: 'First');
    await settle();
    final second = NativeUI.alert(title: 'Second');
    expect(await first, isNull);
    await settle();
    await NativeUI.dismissAll();
    expect(await second, isNull);
  });

  testWidgets('toast completes false when dismissed', (tester) async {
    final toast = NativeUI.toast('Hello', actionTitle: 'Undo');
    await settle();
    await NativeUI.dismissAll();
    expect(await toast, isFalse);
  });

  testWidgets('a new toast replaces the visible one', (tester) async {
    final first = NativeUI.toast('One');
    await settle();
    final second = NativeUI.toast('Two');
    expect(await first, isFalse);
    await NativeUI.dismissAll();
    expect(await second, isFalse);
  });

  testWidgets('loading, haptics and themed calls work', (tester) async {
    await NativeUI.showLoading(message: 'Working');
    await NativeUI.showLoading(message: 'Still working');
    await settle();
    await NativeUI.hideLoading();
    await NativeUI.haptic(NativeHaptic.selection);
    final themed = NativeUI.alert(
      title: 'Themed',
      theme: const NativeUITheme(
        tintColor: Color(0xFFE65100),
        appearance: NativeUIAppearance.dark,
      ),
    );
    await settle();
    await NativeUI.dismissAll();
    expect(await themed, isNull);
  });
}
