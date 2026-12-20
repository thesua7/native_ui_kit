import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';

/// Everything native UI can do. `NativeUI` forwards to an implementation of
/// this interface: the platform one by default, or a fake installed with
/// `NativeUI.debugOverride`.
///
/// Every method returns `null` when the user cancels and throws a
/// `NativeUIException` for invalid input or when nothing can be presented.
abstract interface class NativeUIPlatform {
  /// Sets the default theme and modal policy for later calls.
  Future<void> configure(
    NativeUITheme theme, {
    PresentationPolicy policy = PresentationPolicy.queue,
  });

  /// Closes visible native UI and drops queued requests; they return `null`.
  Future<void> dismissAll();

  /// Shows an alert and returns the index of the tapped non-cancel action.
  Future<int?> alert({
    String? title,
    String? message,
    List<DialogAction> actions = const [],
    NativeUITheme? theme,
  });
}
