import 'package:flutter/services.dart';
import 'package:native_ui_kit/src/messages.g.dart';
import 'package:native_ui_kit/src/models/dialog_action.dart';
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
