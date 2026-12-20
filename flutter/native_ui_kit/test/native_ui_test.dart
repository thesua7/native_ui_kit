import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/messages.g.dart';

import 'fake_host_api.dart';

void main() {
  late FakeHostApi api;

  setUp(() {
    api = FakeHostApi();
    NativeUI.debugOverride(PigeonNativeUI(api: api));
  });

  tearDown(() => NativeUI.debugOverride(null));

  group('alert', () {
    test('sends title, message, actions and theme', () async {
      api.nextResult = 1;
      final result = await NativeUI.alert(
        title: 'Delete?',
        message: 'Gone forever.',
        actions: const [
          DialogAction('Cancel', style: ActionStyle.cancel),
          DialogAction('Delete', style: ActionStyle.destructive),
        ],
        theme: const NativeUITheme(
          tintColor: Color(0xFF112233),
          appearance: NativeUIAppearance.dark,
        ),
      );
      expect(result, 1);
      final message = api.messages.single as AlertMessage;
      expect(message.title, 'Delete?');
      expect(message.message, 'Gone forever.');
      expect(message.actions.map((a) => a.style), [
        ActionStyleMessage.cancel,
        ActionStyleMessage.destructive,
      ]);
      expect(message.theme?.tintArgb, 0xFF112233);
      expect(message.theme?.appearance, AppearanceMessage.dark);
    });

    test('returns null on cancel', () async {
      api.nextResult = null;
      expect(await NativeUI.alert(title: 'Hi'), isNull);
      expect((api.messages.single as AlertMessage).theme, isNull);
    });

    test('maps platform errors to NativeUIException', () async {
      api.nextError = PlatformException(
        code: 'invalid_argument',
        message: 'An alert needs a title or a message.',
      );
      await expectLater(
        NativeUI.alert(),
        throwsA(
          isA<NativeUIException>()
              .having((e) => e.code, 'code', NativeUIErrorCode.invalidArgument)
              .having((e) => e.message, 'message', contains('title')),
        ),
      );
    });

    test('unknown error codes map to unknown', () async {
      api.nextError = PlatformException(code: 'weird');
      await expectLater(
        NativeUI.alert(title: 'x'),
        throwsA(
          isA<NativeUIException>().having(
            (e) => e.code,
            'code',
            NativeUIErrorCode.unknown,
          ),
        ),
      );
    });
  });

  group('configure', () {
    test('sends theme and policy', () async {
      await NativeUI.configure(
        const NativeUITheme(appearance: NativeUIAppearance.light),
        policy: PresentationPolicy.reject,
      );
      final [theme as ThemeMessage, policy as PolicyMessage] =
          api.messages.single as List<Object>;
      expect(theme.appearance, AppearanceMessage.light);
      expect(theme.tintArgb, isNull);
      expect(policy, PolicyMessage.reject);
    });
  });

  test('dismissAll is forwarded', () async {
    await NativeUI.dismissAll();
    expect(api.messages.single, 'dismissAll');
  });

  group('models', () {
    test('NativeUITheme.fromFlutter uses primary color and brightness', () {
      final data = ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
        ),
      );
      final theme = NativeUITheme.fromFlutter(data);
      expect(theme.tintColor, data.colorScheme.primary);
      expect(theme.appearance, NativeUIAppearance.dark);
    });

    test('value equality', () {
      expect(const DialogAction('a'), const DialogAction('a'));
      expect(const NativeUITheme(), const NativeUITheme());
      expect(
        NativeUIErrorCode.fromValue('app_in_background'),
        NativeUIErrorCode.appInBackground,
      );
    });

    test('instance falls back to the platform implementation', () {
      NativeUI.debugOverride(null);
      expect(NativeUI.instance, isA<PigeonNativeUI>());
    });
  });
}
