import 'package:flutter/services.dart';
import 'package:native_ui_kit/src/messages.g.dart';
import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/native_menu_item.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
import 'package:native_ui_kit/src/native_ui_exception.dart';
import 'package:native_ui_kit/src/native_ui_platform.dart';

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
    String? confirmTitle,
    String? cancelTitle,
    NativeUITheme? theme,
  }) => _guard(
    () => _api.showTextInput(
      TextInputMessage(
        title: title,
        message: message,
        placeholder: placeholder,
        initialText: initialText,
        keyboard: KeyboardMessage.values.byName(keyboard.name),
        secure: secure,
        maxLength: maxLength,
        confirmTitle: confirmTitle,
        cancelTitle: cancelTitle,
        theme: _themeOrNull(theme),
      ),
    ),
  );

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
