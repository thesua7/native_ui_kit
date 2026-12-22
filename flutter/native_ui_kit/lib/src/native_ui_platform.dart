import 'dart:ui';

import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;

import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/feedback.dart';
import 'package:native_ui_kit/src/models/native_menu_item.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
import 'package:native_ui_kit/src/native_ui_cancel_token.dart';

/// The loading HUD's default timeout: long enough for slow networks, short
/// enough that a missed `hideLoading` never locks the app.
const Duration defaultLoadingTimeout = Duration(seconds: 30);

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
    NativeUICancelToken? cancelToken,
  });

  /// Shows an action sheet and returns the index of the chosen item.
  Future<int?> actionSheet({
    required List<NativeMenuItem> items,
    String? title,
    String? message,
    String? cancelTitle,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows a dialog with one text field and returns the entered text.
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
  });

  /// Shows a menu anchored to [anchor] and returns the index of the chosen
  /// item.
  Future<int?> contextMenu({
    required List<NativeMenuItem> items,
    required Rect anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows the system date picker and returns the chosen day (at local
  /// midnight).
  Future<DateTime?> datePicker({
    String? title,
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows the system time picker and returns the chosen time.
  Future<TimeOfDay?> timePicker({
    String? title,
    TimeOfDay? initialTime,
    bool? use24HourFormat,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows the system date range picker and returns the chosen range.
  Future<DateTimeRange?> dateRangePicker({
    String? title,
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows the system share sheet and returns the chosen target.
  Future<String?> share({
    String? text,
    Uri? url,
    List<String> files = const [],
    String? mimeType,
    String? subject,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  });

  /// Shows a short message and returns whether its action was tapped.
  Future<bool> toast(
    String message, {
    NativeToastStyle style = NativeToastStyle.info,
    bool long = false,
    String? actionTitle,
    NativeToastPosition? position,
    double offset = 0,
    bool queue = false,
    NativeUITheme? theme,
  });

  /// Shows a blocking progress overlay until [hideLoading], or until
  /// [timeout] passes. [onEnd] reports a timeout or a cancel by the user.
  Future<void> showLoading({
    String? message,
    Duration? timeout = defaultLoadingTimeout,
    bool cancellable = false,
    void Function(NativeLoadingEnd reason)? onEnd,
    NativeUITheme? theme,
  });

  /// Hides the progress overlay.
  Future<void> hideLoading();

  /// Plays haptic feedback.
  Future<void> haptic(NativeHaptic type);

  /// Asks the store for the in-app review prompt.
  Future<bool> requestReview();
}
