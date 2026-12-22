import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;
import 'package:native_ui_kit/src/messages.g.dart';
import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/feedback.dart';
import 'package:native_ui_kit/src/models/native_menu_item.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
import 'package:native_ui_kit/src/native_ui_cancel_token.dart';
import 'package:native_ui_kit/src/native_ui_exception.dart';
import 'package:native_ui_kit/src/native_ui_platform.dart';
import 'package:native_ui_kit/src/text_input_rules.dart';

/// The real [NativeUIPlatform]: maps types and calls the native core through
/// Pigeon.
class PigeonNativeUI implements NativeUIPlatform {
  /// Creates the platform implementation. [api] is replaceable for tests.
  new({NativeUIHostApi? api}) : _api = api ?? NativeUIHostApi();

  final NativeUIHostApi _api;

  @override
  Future<void> configure(
    NativeUITheme theme, {
    PresentationPolicy policy = PresentationPolicy.queue,
  }) => _guard(
    () =>
        _api.configure(_theme(theme), PolicyMessage.values.byName(policy.name)),
  );

  @override
  Future<void> dismissAll() => _guard(_api.dismissAll);

  @override
  Future<int?> alert({
    String? title,
    String? message,
    List<DialogAction> actions = const [],
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => _modal(
    cancelToken,
    (requestId) => _api.showAlert(
      AlertMessage(
        title: title,
        message: message,
        actions: actions.map(_action).toList(),
        theme: _themeOrNull(theme),
      ),
      requestId,
    ),
  );

  @override
  Future<int?> actionSheet({
    required List<NativeMenuItem> items,
    String? title,
    String? message,
    String? cancelTitle,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => _modal(
    cancelToken,
    (requestId) => _api.showActionSheet(
      ActionSheetMessage(
        title: title,
        message: message,
        items: items.map(_item).toList(),
        cancelTitle: cancelTitle,
        anchor: anchor == null ? null : _rect(anchor),
        theme: _themeOrNull(theme),
      ),
      requestId,
    ),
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
    String? label,
    NativeContentType? contentType,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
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
    return _modal(
      cancelToken,
      (requestId) => _api.showTextInput(
        TextInputMessage(
          title: title,
          message: message,
          placeholder: placeholder,
          initialText: initialText,
          keyboard: KeyboardMessage.values.byName(keyboard.name),
          secure: secure,
          maxLength: maxLength,
          required: required,
          requiredError: requiredError,
          minLength: minLength,
          minLengthError: minLengthError,
          pattern: pattern,
          patternError: patternError,
          confirmTitle: confirmTitle,
          cancelTitle: cancelTitle,
          label: label,
          contentType: contentType == null
              ? null
              : ContentTypeMessage.values.byName(contentType.name),
          theme: _themeOrNull(theme),
        ),
        requestId,
      ),
    );
  }

  @override
  Future<int?> contextMenu({
    required List<NativeMenuItem> items,
    required Rect anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => _modal(
    cancelToken,
    (requestId) => _api.showContextMenu(
      ContextMenuMessage(
        items: items.map(_item).toList(),
        anchor: _rect(anchor),
        theme: _themeOrNull(theme),
      ),
      requestId,
    ),
  );

  @override
  Future<DateTime?> datePicker({
    String? title,
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) async {
    final result = await _modal(
      cancelToken,
      (requestId) => _api.showDatePicker(
        DatePickerMessage(
          title: title,
          initial: _date(initialDate),
          minimum: _date(firstDate),
          maximum: _date(lastDate),
          theme: _themeOrNull(theme),
        ),
        requestId,
      ),
    );
    return result == null ? null : _day(result);
  }

  @override
  Future<TimeOfDay?> timePicker({
    String? title,
    TimeOfDay? initialTime,
    bool? use24HourFormat,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) async {
    final result = await _modal(
      cancelToken,
      (requestId) => _api.showTimePicker(
        TimePickerMessage(
          title: title,
          initial: initialTime == null
              ? null
              : TimeMessage(hour: initialTime.hour, minute: initialTime.minute),
          use24Hour: use24HourFormat,
          theme: _themeOrNull(theme),
        ),
        requestId,
      ),
    );
    return result == null
        ? null
        : TimeOfDay(hour: result.hour, minute: result.minute);
  }

  @override
  Future<DateTimeRange?> dateRangePicker({
    String? title,
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) async {
    final initial = initialRange == null
        ? null
        : DateRangeMessage(
            start: _date(initialRange.start)!,
            end: _date(initialRange.end)!,
          );
    final result = await _modal(
      cancelToken,
      (requestId) => _api.showDateRangePicker(
        DateRangePickerMessage(
          title: title,
          initial: initial,
          minimum: _date(firstDate),
          maximum: _date(lastDate),
          theme: _themeOrNull(theme),
        ),
        requestId,
      ),
    );
    return result == null
        ? null
        : DateTimeRange(start: _day(result.start), end: _day(result.end));
  }

  @override
  Future<String?> share({
    String? text,
    Uri? url,
    List<String> files = const [],
    String? mimeType,
    String? subject,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => _modal(
    cancelToken,
    (requestId) => _api.share(
      ShareMessage(
        text: text,
        url: url?.toString(),
        files: files,
        mimeType: mimeType,
        subject: subject,
        anchor: anchor == null ? null : _rect(anchor),
        theme: _themeOrNull(theme),
      ),
      requestId,
    ),
  );

  @override
  Future<bool> toast(
    String message, {
    NativeToastStyle style = NativeToastStyle.info,
    bool long = false,
    String? actionTitle,
    NativeToastPosition? position,
    double offset = 0,
    bool queue = false,
    NativeUITheme? theme,
  }) => _guard(
    () => _api.showToast(
      ToastMessage(
        message: message,
        style: ToastStyleMessage.values[style.index],
        long: long,
        actionTitle: actionTitle,
        position: position == null
            ? null
            : ToastPositionMessage.values.byName(position.name),
        offset: offset,
        queues: queue,
        theme: _themeOrNull(theme),
      ),
    ),
  );

  @override
  Future<void> showLoading({
    String? message,
    Duration? timeout = defaultLoadingTimeout,
    bool cancellable = false,
    void Function(NativeLoadingEnd reason)? onEnd,
    NativeUITheme? theme,
  }) {
    if (timeout != null && timeout <= Duration.zero) {
      return Future.error(
        const NativeUIException(
          NativeUIErrorCode.invalidArgument,
          'timeout must be positive.',
        ),
      );
    }
    _onLoadingEnd = onEnd;
    if (onEnd != null) _listenForEvents();
    return _guard(
      () => _api.showLoading(
        message,
        _themeOrNull(theme),
        LoadingOptionsMessage(
          timeoutMs: timeout?.inMilliseconds,
          cancellable: cancellable,
        ),
      ),
    );
  }

  @override
  Future<void> hideLoading() {
    _onLoadingEnd = null;
    return _guard(_api.hideLoading);
  }

  void Function(NativeLoadingEnd reason)? _onLoadingEnd;

  /// Delivers the native "loading closed" event to the current `onEnd`.
  @visibleForTesting
  void handleLoadingEnd(NativeLoadingEnd reason) {
    final callback = _onLoadingEnd;
    _onLoadingEnd = null;
    callback?.call(reason);
  }

  bool _listening = false;
  int _nextRequest = 0;

  void _listenForEvents() {
    if (_listening) return;
    _listening = true;
    NativeUIFlutterApi.setUp(_Events(this));
  }

  /// Runs a modal call; [token] can close it alone (it then returns `null`).
  Future<T?> _modal<T>(
    NativeUICancelToken? token,
    Future<T?> Function(String? requestId) call,
  ) async {
    if (token == null) return await _guard(() => call(null));
    if (token.isCancelled) return null;
    final id = 'r${_nextRequest++}';
    final remove = token.addListener(
      () => _api.cancelRequest(id).catchError((Object _) {}),
    );
    try {
      return await _guard(() => call(id));
    } finally {
      remove();
    }
  }

  @override
  Future<void> haptic(NativeHaptic type) =>
      _guard(() => _api.haptic(HapticMessage.values[type.index]));

  @override
  Future<bool> requestReview() => _guard(_api.requestReview);

  static DateMessage? _date(DateTime? date) => date == null
      ? null
      : DateMessage(year: date.year, month: date.month, day: date.day);

  static DateTime _day(DateMessage date) =>
      DateTime(date.year, date.month, date.day);

  static MenuItemMessage _item(NativeMenuItem item) => MenuItemMessage(
    title: item.title,
    iosIcon: item.iosIcon,
    androidIcon: item.androidIcon,
    destructive: item.destructive,
  );

  static RectMessage _rect(Rect rect) => RectMessage(
    x: rect.left,
    y: rect.top,
    width: rect.width,
    height: rect.height,
  );

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw NativeUIException(
        NativeUIErrorCode.fromValue(error.code),
        error.message ?? error.code,
      );
    }
  }

  static DialogActionMessage _action(DialogAction action) =>
      DialogActionMessage(
        title: action.title,
        style: ActionStyleMessage.values.byName(action.style.name),
      );

  static ThemeMessage? _themeOrNull(NativeUITheme? theme) =>
      theme == null ? null : _theme(theme);

  static ThemeMessage _theme(NativeUITheme theme) => ThemeMessage(
    tintArgb: theme.tintColor?.toARGB32(),
    appearance: AppearanceMessage.values.byName(theme.appearance.name),
  );
}

class _Events implements NativeUIFlutterApi {
  new(this._owner);

  final PigeonNativeUI _owner;

  @override
  void onLoadingEnd(LoadingEndMessage reason) =>
      _owner.handleLoadingEnd(NativeLoadingEnd.values.byName(reason.name));
}
