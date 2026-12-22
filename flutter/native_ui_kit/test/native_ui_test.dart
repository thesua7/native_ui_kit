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

  group('actionSheet', () {
    test('maps items, anchor and returns the index', () async {
      api.nextResult = 0;
      final index = await NativeUI.actionSheet(
        title: 'Photo',
        items: const [
          NativeMenuItem(
            'Delete',
            iosIcon: 'trash',
            androidIcon: 'ic_delete',
            destructive: true,
          ),
        ],
        cancelTitle: 'Close',
        anchor: const Rect.fromLTWH(1, 2, 3, 4),
      );
      expect(index, 0);
      final message = api.messages.single as ActionSheetMessage;
      expect(message.items.single.iosIcon, 'trash');
      expect(message.items.single.androidIcon, 'ic_delete');
      expect(message.items.single.destructive, isTrue);
      expect(message.cancelTitle, 'Close');
      expect(
        [message.anchor?.x, message.anchor?.y, message.anchor?.width],
        [1, 2, 3],
      );
    });

    test('returns null on cancel', () async {
      expect(
        await NativeUI.actionSheet(items: const [NativeMenuItem('A')]),
        isNull,
      );
    });
  });

  group('textInput', () {
    test('maps every option and returns the text', () async {
      api.nextResult = 'secret';
      final text = await NativeUI.textInput(
        title: 'PIN',
        placeholder: '4 digits',
        initialText: '1',
        keyboard: NativeKeyboardType.number,
        secure: true,
        maxLength: 4,
        confirmTitle: 'Go',
        cancelTitle: 'Stop',
      );
      expect(text, 'secret');
      final message = api.messages.single as TextInputMessage;
      expect(message.keyboard, KeyboardMessage.number);
      expect(message.secure, isTrue);
      expect(message.maxLength, 4);
      expect(message.placeholder, '4 digits');
      expect(message.initialText, '1');
      expect([message.confirmTitle, message.cancelTitle], ['Go', 'Stop']);
    });

    test('returns null on cancel', () async {
      expect(await NativeUI.textInput(title: 'Name'), isNull);
    });

    test('maps validation rules', () async {
      api.nextResult = 'abcd';
      await NativeUI.textInput(
        title: 'Code',
        required: true,
        requiredError: 'Required',
        minLength: 4,
        minLengthError: 'Too short',
        pattern: '[a-z]+',
        patternError: 'Letters only',
      );
      final message = api.messages.single as TextInputMessage;
      expect(message.required, isTrue);
      expect(message.requiredError, 'Required');
      expect(message.minLength, 4);
      expect(message.minLengthError, 'Too short');
      expect(message.pattern, '[a-z]+');
      expect(message.patternError, 'Letters only');
    });

    test('rules default to none', () async {
      await NativeUI.textInput(title: 'Name');
      final message = api.messages.single as TextInputMessage;
      expect(message.required, isFalse);
      expect([message.minLength, message.pattern], [null, null]);
    });

    for (final (label, call) in <(String, Future<String?> Function())>[
      (
        'required without an error text',
        () => NativeUI.textInput(title: 'T', required: true),
      ),
      (
        'blank requiredError',
        () =>
            NativeUI.textInput(title: 'T', required: true, requiredError: ' '),
      ),
      (
        'negative minLength',
        () => NativeUI.textInput(title: 'T', minLength: -1),
      ),
      (
        'minLength above maxLength',
        () => NativeUI.textInput(title: 'T', minLength: 5, maxLength: 4),
      ),
    ]) {
      test('rejects $label before reaching the platform', () async {
        await expectLater(
          call(),
          throwsA(
            isA<NativeUIException>().having(
              (e) => e.code,
              'code',
              NativeUIErrorCode.invalidArgument,
            ),
          ),
        );
        expect(api.messages, isEmpty);
      });
    }

    test('checkTextInputRules accepts valid rules', () {
      expect(
        checkTextInputRules(
          required: true,
          requiredError: 'x',
          minLength: 2,
          maxLength: 2,
        ),
        isNull,
      );
    });
  });

  group('contextMenu', () {
    test('maps items and anchor', () async {
      api.nextResult = 1;
      final index = await NativeUI.contextMenu(
        items: const [NativeMenuItem('Copy'), NativeMenuItem('Paste')],
        anchor: const Rect.fromLTWH(10, 20, 30, 40),
      );
      expect(index, 1);
      final message = api.messages.single as ContextMenuMessage;
      expect(message.items.map((i) => i.title), ['Copy', 'Paste']);
      expect(message.anchor.height, 40);
    });
  });

  group('pickers', () {
    test('datePicker sends days and returns local midnight', () async {
      api.nextResult = DateMessage(year: 2026, month: 3, day: 14);
      final day = await NativeUI.datePicker(
        initialDate: DateTime(2026, 3, 1, 15, 30),
        firstDate: DateTime(2026),
      );
      expect(day, DateTime(2026, 3, 14));
      final message = api.messages.single as DatePickerMessage;
      expect(message.initial?.day, 1);
      expect(message.minimum?.month, 1);
      expect(message.maximum, isNull);
    });

    test('timePicker maps TimeOfDay both ways', () async {
      api.nextResult = TimeMessage(hour: 21, minute: 5);
      final time = await NativeUI.timePicker(
        initialTime: const TimeOfDay(hour: 9, minute: 30),
        use24HourFormat: true,
      );
      expect(time, const TimeOfDay(hour: 21, minute: 5));
      final message = api.messages.single as TimePickerMessage;
      expect(message.initial?.hour, 9);
      expect(message.use24Hour, isTrue);
    });

    test('dateRangePicker maps ranges and cancel', () async {
      api.nextResult = DateRangeMessage(
        start: DateMessage(year: 2026, month: 5, day: 1),
        end: DateMessage(year: 2026, month: 5, day: 9),
      );
      final range = await NativeUI.dateRangePicker(
        initialRange: DateTimeRange(
          start: DateTime(2026, 4, 2),
          end: DateTime(2026, 4, 3),
        ),
      );
      expect(range?.duration.inDays, 8);
      expect(
        (api.messages.single as DateRangePickerMessage).initial?.end.day,
        3,
      );
      api.nextResult = null;
      expect(await NativeUI.dateRangePicker(), isNull);
    });
  });

  group('feedback', () {
    test('share maps content and returns the target', () async {
      api.nextResult = 'com.example.mail';
      final target = await NativeUI.share(
        text: 'Hi',
        url: Uri.parse('https://flutter.dev'),
        files: const ['/tmp/a.png'],
        anchor: const Rect.fromLTWH(1, 2, 3, 4),
      );
      expect(target, 'com.example.mail');
      final message = api.messages.single as ShareMessage;
      expect(message.url, 'https://flutter.dev');
      expect(message.files, ['/tmp/a.png']);
      expect(message.anchor?.width, 3);
    });

    test('toast maps style and returns action result', () async {
      api.nextResult = true;
      final tapped = await NativeUI.toast(
        'Deleted',
        style: NativeToastStyle.error,
        actionTitle: 'Undo',
      );
      expect(tapped, isTrue);
      final message = api.messages.single as ToastMessage;
      expect(message.style, ToastStyleMessage.error);
      expect(message.long, isFalse);
    });

    test('loading, haptic and review reach the host', () async {
      api.nextResult = false;
      await NativeUI.showLoading(message: 'Saving');
      await NativeUI.haptic(NativeHaptic.warning);
      await NativeUI.hideLoading();
      expect(await NativeUI.requestReview(), isFalse);
      final loading = api.messages.first as List<Object?>;
      expect(loading.take(2), ['showLoading', 'Saving']);
      final options = loading[2]! as LoadingOptionsMessage;
      expect(options.timeoutMs, 30000);
      expect(options.cancellable, isFalse);
      expect(api.messages.skip(1), [
        HapticMessage.warning,
        'hideLoading',
        'requestReview',
      ]);
    });

    test('toast errors become NativeUIException', () async {
      api.nextError = PlatformException(code: 'app_in_background');
      await expectLater(
        NativeUI.toast('Hi'),
        throwsA(
          isA<NativeUIException>().having(
            (e) => e.code,
            'code',
            NativeUIErrorCode.appInBackground,
          ),
        ),
      );
    });
  });

  testWidgets('anchorOf returns the global rect of a widget', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.only(left: 10, top: 20),
          child: Align(
            alignment: Alignment.topLeft,
            child: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox(width: 50, height: 30);
              },
            ),
          ),
        ),
      ),
    );
    expect(NativeUI.anchorOf(captured), const Rect.fromLTWH(10, 20, 50, 30));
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

  group('prod-ready options', () {
    test('textInput sends label and content type', () async {
      api.nextResult = 'a@b.c';
      await NativeUI.textInput(
        title: 'Email',
        label: 'Email',
        contentType: NativeContentType.email,
      );
      final message = api.messages.single as TextInputMessage;
      expect(message.label, 'Email');
      expect(message.contentType, ContentTypeMessage.email);
    });

    test('toast sends position, offset and queue', () async {
      api.nextResult = false;
      await NativeUI.toast(
        'Hi',
        position: NativeToastPosition.bottom,
        offset: 56,
        queue: true,
      );
      final message = api.messages.single as ToastMessage;
      expect(message.position, ToastPositionMessage.bottom);
      expect(message.offset, 56);
      expect(message.queues, isTrue);
    });

    test('loading options, validation and onEnd', () async {
      final ends = <NativeLoadingEnd>[];
      await NativeUI.showLoading(
        timeout: null,
        cancellable: true,
        onEnd: ends.add,
      );
      final options =
          (api.messages.single as List<Object?>)[2]! as LoadingOptionsMessage;
      expect(options.timeoutMs, isNull);
      expect(options.cancellable, isTrue);
      (NativeUI.instance as PigeonNativeUI)
        ..handleLoadingEnd(NativeLoadingEnd.cancelled)
        ..handleLoadingEnd(NativeLoadingEnd.timedOut);
      expect(ends, [NativeLoadingEnd.cancelled], reason: 'Delivered once');
      await expectLater(
        NativeUI.showLoading(timeout: Duration.zero),
        throwsA(
          isA<NativeUIException>().having(
            (e) => e.code,
            'code',
            NativeUIErrorCode.invalidArgument,
          ),
        ),
      );
    });

    test('cancel token closes only its own request', () async {
      api.holdModals = true;
      final token = NativeUICancelToken();
      final pending = NativeUI.alert(title: 'A', cancelToken: token);
      api.nextResult = 1;
      expect(await NativeUI.alert(title: 'B'), 1);
      expect(api.requestIds, [isNotNull, isNull]);
      token.cancel();
      expect(await pending, isNull);
      expect(api.cancelled, [api.requestIds.first]);
      expect(
        await NativeUI.alert(title: 'C', cancelToken: token),
        isNull,
        reason: 'An already cancelled token shows nothing',
      );
      expect(api.messages.length, 2);
    });

    test('unsupported platforms throw unsupported or do nothing', () async {
      NativeUI.debugOverride(const UnsupportedNativeUI());
      await NativeUI.dismissAll();
      await NativeUI.hideLoading();
      await NativeUI.haptic(NativeHaptic.light);
      await expectLater(
        NativeUI.alert(title: 'Hi'),
        throwsA(
          isA<NativeUIException>().having(
            (e) => e.code,
            'code',
            NativeUIErrorCode.unsupported,
          ),
        ),
      );
    });
  });
}
