import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit_test/src/calls.dart';

/// Answers a recorded call. Return a value, or a `Future` of one.
typedef Answer<C extends NativeUICall, R> = FutureOr<R> Function(C call);

/// A scriptable stand-in for the native platform.
///
/// Every call is recorded in [calls]. Modal calls (alerts, sheets, inputs,
/// menus, pickers, share) need an answer: stub one with `whenAlert`,
/// `whenDatePicker`, ... or answer all of them with "cancelled" through
/// [whenAnyCancel]. An unanswered modal call throws a [StateError] that names
/// the missing stub. Text input rejects the same invalid rules as the
/// platform (except regex syntax) with `invalid_argument`. Toasts answer
/// `false` and review answers `true` unless stubbed.
///
/// ```dart
/// final fake = FakeNativeUI()..install();
/// addTearDown(fake.uninstall);
/// fake.whenActionSheet((call) => 0);
/// ```
class FakeNativeUI implements NativeUIPlatform {
  final List<NativeUICall> _calls = [];
  final Map<Type, Answer<NativeUICall, Object?>> _answers = {};
  bool _cancelAll = false;

  /// Every call so far, oldest first.
  List<NativeUICall> get calls => List.unmodifiable(_calls);

  /// The recorded calls of type [C], oldest first.
  List<C> callsOf<C extends NativeUICall>() => _calls.whereType<C>().toList();

  /// Whether a loading overlay is currently shown.
  bool get isLoading {
    final last = _calls.lastWhere(
      (call) => call is ShowLoadingCall || call is HideLoadingCall,
      orElse: HideLoadingCall.new,
    );
    return last is ShowLoadingCall;
  }

  /// Makes this fake the implementation behind `NativeUI`.
  // This package exists to be used from tests.
  // ignore: invalid_use_of_visible_for_testing_member
  void install() => NativeUI.debugOverride(this);

  /// Restores the real platform implementation.
  // ignore: invalid_use_of_visible_for_testing_member
  void uninstall() => NativeUI.debugOverride(null);

  /// Forgets recorded calls and stubs.
  void reset() {
    _calls.clear();
    _answers.clear();
    _cancelAll = false;
  }

  /// Answers every modal call without its own stub as cancelled (`null`).
  void whenAnyCancel() => _cancelAll = true;

  /// Answers alerts with the tapped action index (`null` = cancelled).
  void whenAlert(Answer<AlertCall, int?> answer) => _stub(answer);

  /// Answers action sheets with the chosen item index.
  void whenActionSheet(Answer<ActionSheetCall, int?> answer) => _stub(answer);

  /// Answers text inputs with the entered text.
  void whenTextInput(Answer<TextInputCall, String?> answer) => _stub(answer);

  /// Answers context menus with the chosen item index.
  void whenContextMenu(Answer<ContextMenuCall, int?> answer) => _stub(answer);

  /// Answers date pickers with the chosen day.
  void whenDatePicker(Answer<DatePickerCall, DateTime?> answer) =>
      _stub(answer);

  /// Answers time pickers with the chosen time.
  void whenTimePicker(Answer<TimePickerCall, TimeOfDay?> answer) =>
      _stub(answer);

  /// Answers date range pickers with the chosen range.
  void whenDateRangePicker(
    Answer<DateRangePickerCall, DateTimeRange?> answer,
  ) => _stub(answer);

  /// Answers share sheets with the chosen target.
  void whenShare(Answer<ShareCall, String?> answer) => _stub(answer);

  /// Answers toasts with whether the action was tapped.
  void whenToast(Answer<ToastCall, bool> answer) => _stub(answer);

  /// Answers review requests with whether the flow ran.
  void whenReview(Answer<ReviewCall, bool> answer) => _stub(answer);

  /// Makes calls of type [C] fail with a `NativeUIException` of [code].
  void whenError<C extends NativeUICall>(NativeUIErrorCode code) {
    _answers[C] = (_) => throw NativeUIException(code, 'Stubbed $code');
  }

  /// Fails the test unless a call of type [C] (matching [where]) was made.
  ///
  /// ```dart
  /// fake.verifyShown<AlertCall>((call) => call.title == 'Delete?');
  /// ```
  C verifyShown<C extends NativeUICall>([bool Function(C call)? where]) {
    final matches = callsOf<C>().where(where ?? (_) => true);
    if (matches.isEmpty) {
      fail(
        'Expected a $C${where == null ? '' : ' matching the predicate'}, '
        'but the calls were: ${_calls.map((c) => c.runtimeType).toList()}',
      );
    }
    return matches.last;
  }

  /// Fails the test if a call of type [C] (matching [where]) was made.
  void verifyNotShown<C extends NativeUICall>([bool Function(C call)? where]) {
    final matches = callsOf<C>().where(where ?? (_) => true);
    if (matches.isNotEmpty) fail('Expected no $C, but found ${matches.length}');
  }

  void _stub<C extends NativeUICall, R>(Answer<C, R> answer) {
    _answers[C] = (call) => answer(call as C);
  }

  Future<R> _record<C extends NativeUICall, R>(
    C call, {
    required bool modal,
    required R fallback,
  }) async {
    _calls.add(call);
    final answer = _answers[C];
    if (answer != null) return await answer(call) as R;
    if (!modal || _cancelAll) return fallback;
    throw StateError(
      'FakeNativeUI has no answer for $C. Stub one with '
      'when${'$C'.replaceAll('Call', '')}(...) or call whenAnyCancel().',
    );
  }

  @override
  Future<void> configure(
    NativeUITheme theme, {
    PresentationPolicy policy = PresentationPolicy.queue,
  }) => _record(ConfigureCall(theme, policy), modal: false, fallback: null);

  @override
  Future<void> dismissAll() =>
      _record(const DismissAllCall(), modal: false, fallback: null);

  @override
  Future<int?> alert({
    String? title,
    String? message,
    List<DialogAction> actions = const [],
    NativeUITheme? theme,
  }) => _record(
    AlertCall(title: title, message: message, actions: actions, theme: theme),
    modal: true,
    fallback: null,
  );

  @override
  Future<int?> actionSheet({
    required List<NativeMenuItem> items,
    String? title,
    String? message,
    String? cancelTitle,
    Rect? anchor,
    NativeUITheme? theme,
  }) => _record(
    ActionSheetCall(
      items: items,
      title: title,
      message: message,
      cancelTitle: cancelTitle,
      anchor: anchor,
      theme: theme,
    ),
    modal: true,
    fallback: null,
  );

  @override
  Future<String?> textInput({
    String? title,
    String? message,
    String? placeholder,
    String? initialText,
    NativeKeyboardType keyboard = NativeKeyboardType.text,
    bool secure = false,
    int? maxLength,
    bool required = false,
    String? requiredError,
    int? minLength,
    String? minLengthError,
    String? pattern,
    String? patternError,
    String? confirmTitle,
    String? cancelTitle,
    NativeUITheme? theme,
  }) {
    final invalid = checkTextInputRules(
      required: required,
      requiredError: requiredError,
      minLength: minLength,
      maxLength: maxLength,
    );
    if (invalid != null) {
      return Future.error(
        NativeUIException(NativeUIErrorCode.invalidArgument, invalid),
      );
    }
    return _record(
      TextInputCall(
        title: title,
        message: message,
        placeholder: placeholder,
        initialText: initialText,
        keyboard: keyboard,
        secure: secure,
        maxLength: maxLength,
        confirmTitle: confirmTitle,
        cancelTitle: cancelTitle,
        required: required,
        requiredError: requiredError,
        minLength: minLength,
        minLengthError: minLengthError,
        pattern: pattern,
        patternError: patternError,
        theme: theme,
      ),
      modal: true,
      fallback: null,
    );
  }

  @override
  Future<int?> contextMenu({
    required List<NativeMenuItem> items,
    required Rect anchor,
    NativeUITheme? theme,
  }) => _record(
    ContextMenuCall(items: items, anchor: anchor, theme: theme),
    modal: true,
    fallback: null,
  );

  @override
  Future<DateTime?> datePicker({
    String? title,
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
  }) => _record(
    DatePickerCall(
      title: title,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      theme: theme,
    ),
    modal: true,
    fallback: null,
  );

  @override
  Future<TimeOfDay?> timePicker({
    String? title,
    TimeOfDay? initialTime,
    bool? use24HourFormat,
    NativeUITheme? theme,
  }) => _record(
    TimePickerCall(
      title: title,
      initialTime: initialTime,
      use24HourFormat: use24HourFormat,
      theme: theme,
    ),
    modal: true,
    fallback: null,
  );

  @override
  Future<DateTimeRange?> dateRangePicker({
    String? title,
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
  }) => _record(
    DateRangePickerCall(
      title: title,
      initialRange: initialRange,
      firstDate: firstDate,
      lastDate: lastDate,
      theme: theme,
    ),
    modal: true,
    fallback: null,
  );

  @override
  Future<String?> share({
    String? text,
    Uri? url,
    List<String> files = const [],
    String? mimeType,
    String? subject,
    Rect? anchor,
    NativeUITheme? theme,
  }) => _record(
    ShareCall(
      text: text,
      url: url,
      files: files,
      mimeType: mimeType,
      subject: subject,
      anchor: anchor,
      theme: theme,
    ),
    modal: true,
    fallback: null,
  );

  @override
  Future<bool> toast(
    String message, {
    NativeToastStyle style = NativeToastStyle.info,
    bool long = false,
    String? actionTitle,
    NativeUITheme? theme,
  }) => _record(
    ToastCall(
      message,
      style: style,
      long: long,
      actionTitle: actionTitle,
      theme: theme,
    ),
    modal: false,
    fallback: false,
  );

  @override
  Future<void> showLoading({String? message, NativeUITheme? theme}) => _record(
    ShowLoadingCall(message: message, theme: theme),
    modal: false,
    fallback: null,
  );

  @override
  Future<void> hideLoading() =>
      _record(const HideLoadingCall(), modal: false, fallback: null);

  @override
  Future<void> haptic(NativeHaptic type) =>
      _record(HapticCall(type), modal: false, fallback: null);

  @override
  Future<bool> requestReview() =>
      _record(const ReviewCall(), modal: false, fallback: true);
}
