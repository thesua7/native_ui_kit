import 'package:flutter/foundation.dart';
import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
import 'package:native_ui_kit/src/native_ui_platform.dart';
import 'package:native_ui_kit/src/pigeon_native_ui.dart';

/// Shows truly native UI. All methods are static and forward to [instance].
///
/// ```dart
/// final index = await NativeUI.alert(title: 'Saved', message: 'All done.');
/// ```
abstract final class NativeUI {
  static final NativeUIPlatform _platform = PigeonNativeUI();
  static NativeUIPlatform? _override;

  /// The implementation in use: the platform one, or the one passed to
  /// [debugOverride].
  static NativeUIPlatform get instance => _override ?? _platform;

  /// Replaces the implementation, e.g. with `FakeNativeUI` in widget tests.
  /// Pass `null` to restore the platform implementation.
  ///
  /// ```dart
  /// NativeUI.debugOverride(FakeNativeUI());
  /// addTearDown(() => NativeUI.debugOverride(null));
  /// ```
  @visibleForTesting
  // A method (not a setter) so tests read `NativeUI.debugOverride(fake)`.
  // ignore: use_setters_to_change_properties
  static void debugOverride(NativeUIPlatform? platform) => _override = platform;

  /// Sets the default theme and modal policy for later calls.
  ///
  /// ```dart
  /// await NativeUI.configure(NativeUITheme.fromFlutter(Theme.of(context)));
  /// ```
  static Future<void> configure(
    NativeUITheme theme, {
    PresentationPolicy policy = PresentationPolicy.queue,
  }) => instance.configure(theme, policy: policy);

  /// Closes visible native UI and drops queued requests; their calls return
  /// `null`. Useful on sign-out or when leaving a screen.
  ///
  /// ```dart
  /// await NativeUI.dismissAll();
  /// ```
  static Future<void> dismissAll() => instance.dismissAll();

  /// Shows an alert (`UIAlertController` on iOS, `MaterialAlertDialog` on
  /// Android).
  ///
  /// Returns the index in [actions] of the tapped button, or `null` when a
  /// cancel action is tapped or the dialog is dismissed. With no [actions] a
  /// single "OK" button is shown.
  ///
  /// ```dart
  /// final index = await NativeUI.alert(
  ///   title: 'Discard draft?',
  ///   actions: const [
  ///     DialogAction('Keep', style: ActionStyle.cancel),
  ///     DialogAction('Discard', style: ActionStyle.destructive),
  ///   ],
  /// );
  /// if (index == 1) discard();
  /// ```
  static Future<int?> alert({
    String? title,
    String? message,
    List<DialogAction> actions = const [],
    NativeUITheme? theme,
  }) => instance.alert(
    title: title,
    message: message,
    actions: actions,
    theme: theme,
  );
}
