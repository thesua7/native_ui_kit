import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;
import 'package:native_ui_kit/src/messages.g.dart';
import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/feedback.dart';
import 'package:native_ui_kit/src/models/native_menu_item.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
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
  }) => _guard(
    () => _api.showAlert(
      AlertMessage(
        title: title,
        message: message,
        actions: actions.map(_action).toList(),
        theme: _themeOrNull(theme),
      ),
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
  }) => _guard(
    () => _api.showActionSheet(
      ActionSheetMessage(
        title: title,
        message: message,
        items: items.map(_item).toList(),
        cancelTitle: cancelTitle,
        anchor: anchor == null ? null : _rect(anchor),
        theme: _themeOrNull(theme),
      ),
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
    return _guard(
      () => _api.showTextInput(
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
          theme: _themeOrNull(theme),
        ),
      ),
    );
  }

  @override
  Future<int?> contextMenu({
    required List<NativeMenuItem> items,
    required Rect anchor,
    NativeUITheme? theme,
  }) => _guard(
    () => _api.showContextMenu(
      ContextMenuMessage(
        items: items.map(_item).toList(),
        anchor: _rect(anchor),
        theme: _themeOrNull(theme),
      ),
    ),
  );

  @override
  Future<DateTime?> datePicker({
    String? title,
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
  }) async {
    final result = await _guard(
      () => _api.showDatePicker(
        DatePickerMessage(
          title: title,
          initial: _date(initialDate),
          minimum: _date(firstDate),
          maximum: _date(lastDate),
          theme: _themeOrNull(theme),
        ),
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
  }) async {
    final result = await _guard(
      () => _api.showTimePicker(
        TimePickerMessage(
          title: title,
          initial: initialTime == null
              ? null
              : TimeMessage(hour: initialTime.hour, minute: initialTime.minute),
          use24Hour: use24HourFormat,
          theme: _themeOrNull(theme),
        ),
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
  }) async {
    final initial = initialRange == null
        ? null
        : DateRangeMessage(
            start: _date(initialRange.start)!,
            end: _date(initialRange.end)!,
          );
    final result = await _guard(
      () => _api.showDateRangePicker(
        DateRangePickerMessage(
          title: title,
          initial: initial,
          minimum: _date(firstDate),
          maximum: _date(lastDate),
          theme: _themeOrNull(theme),
        ),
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
  }) => _guard(
    () => _api.share(
      ShareMessage(
        text: text,
        url: url?.toString(),
        files: files,
        mimeType: mimeType,
        subject: subject,
        anchor: anchor == null ? null : _rect(anchor),
        theme: _themeOrNull(theme),
      ),
    ),
  );

  @override
  Future<bool> toast(
    String message, {
    NativeToastStyle style = NativeToastStyle.info,
    bool long = false,
    String? actionTitle,
    NativeUITheme? theme,
  }) => _guard(
    () => _api.showToast(
      ToastMessage(
        message: message,
        style: ToastStyleMessage.values[style.index],
        long: long,
        actionTitle: actionTitle,
        theme: _themeOrNull(theme),
      ),
    ),
  );

  @override
  Future<void> showLoading({String? message, NativeUITheme? theme}) =>
      _guard(() => _api.showLoading(message, _themeOrNull(theme)));

  @override
  Future<void> hideLoading() => _guard(_api.hideLoading);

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
