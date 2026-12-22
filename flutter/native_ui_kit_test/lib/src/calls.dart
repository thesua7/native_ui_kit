import 'dart:ui';

import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;
import 'package:native_ui_kit/native_ui_kit.dart';

/// One call made to `NativeUI`, as recorded by `FakeNativeUI`.
sealed class NativeUICall {
  const new();

  /// The per-call theme, if any.
  NativeUITheme? get theme => null;
}

/// `NativeUI.configure`.
final class ConfigureCall extends NativeUICall {
  /// Creates the call.
  const new(this.defaultTheme, this.policy);

  /// The default theme that was configured.
  final NativeUITheme defaultTheme;

  /// The configured policy.
  final PresentationPolicy policy;
}

/// `NativeUI.dismissAll`.
final class DismissAllCall extends NativeUICall {
  /// Creates the call.
  const new();
}

/// `NativeUI.alert`.
final class AlertCall extends NativeUICall {
  /// Creates the call.
  const new({required this.actions, this.title, this.message, this.theme});

  /// The alert title.
  final String? title;

  /// The alert message.
  final String? message;

  /// The buttons.
  final List<DialogAction> actions;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.actionSheet`.
final class ActionSheetCall extends NativeUICall {
  /// Creates the call.
  const new({
    required this.items,
    this.title,
    this.message,
    this.cancelTitle,
    this.anchor,
    this.theme,
  });

  /// The sheet title.
  final String? title;

  /// The sheet message.
  final String? message;

  /// The items.
  final List<NativeMenuItem> items;

  /// The cancel button title.
  final String? cancelTitle;

  /// The anchor rectangle.
  final Rect? anchor;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.textInput`.
final class TextInputCall extends NativeUICall {
  /// Creates the call.
  const new({
    required this.keyboard,
    required this.secure,
    this.title,
    this.message,
    this.placeholder,
    this.initialText,
    this.maxLength,
    this.confirmTitle,
    this.cancelTitle,
    this.required = false,
    this.requiredError,
    this.minLength,
    this.minLengthError,
    this.pattern,
    this.patternError,
    this.label,
    this.contentType,
    this.theme,
  });

  /// The field label.
  final String? label;

  /// What the field holds.
  final NativeContentType? contentType;

  /// Whether empty text is rejected.
  final bool required;

  /// The error text for [required].
  final String? requiredError;

  /// The minimum length.
  final int? minLength;

  /// The error text for [minLength].
  final String? minLengthError;

  /// The regex the whole text must match.
  final String? pattern;

  /// The error text for [pattern].
  final String? patternError;

  /// The dialog title.
  final String? title;

  /// The dialog message.
  final String? message;

  /// The field placeholder.
  final String? placeholder;

  /// The initial text.
  final String? initialText;

  /// The keyboard type.
  final NativeKeyboardType keyboard;

  /// Whether the field hides its text.
  final bool secure;

  /// The maximum length.
  final int? maxLength;

  /// The confirm button title.
  final String? confirmTitle;

  /// The cancel button title.
  final String? cancelTitle;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.contextMenu`.
final class ContextMenuCall extends NativeUICall {
  /// Creates the call.
  const new({required this.items, required this.anchor, this.theme});

  /// The items.
  final List<NativeMenuItem> items;

  /// The anchor rectangle.
  final Rect anchor;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.datePicker`.
final class DatePickerCall extends NativeUICall {
  /// Creates the call.
  const new({
    this.title,
    this.initialDate,
    this.firstDate,
    this.lastDate,
    this.theme,
  });

  /// The picker title.
  final String? title;

  /// The initial day.
  final DateTime? initialDate;

  /// The first selectable day.
  final DateTime? firstDate;

  /// The last selectable day.
  final DateTime? lastDate;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.timePicker`.
final class TimePickerCall extends NativeUICall {
  /// Creates the call.
  const new({this.title, this.initialTime, this.use24HourFormat, this.theme});

  /// The picker title.
  final String? title;

  /// The initial time.
  final TimeOfDay? initialTime;

  /// The forced clock format, if any.
  final bool? use24HourFormat;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.dateRangePicker`.
final class DateRangePickerCall extends NativeUICall {
  /// Creates the call.
  const new({
    this.title,
    this.initialRange,
    this.firstDate,
    this.lastDate,
    this.theme,
  });

  /// The picker title.
  final String? title;

  /// The initial range.
  final DateTimeRange? initialRange;

  /// The first selectable day.
  final DateTime? firstDate;

  /// The last selectable day.
  final DateTime? lastDate;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.share`.
final class ShareCall extends NativeUICall {
  /// Creates the call.
  const new({
    required this.files,
    this.text,
    this.url,
    this.mimeType,
    this.subject,
    this.anchor,
    this.theme,
  });

  /// The shared text.
  final String? text;

  /// The shared link.
  final Uri? url;

  /// The shared file paths.
  final List<String> files;

  /// The files' MIME type.
  final String? mimeType;

  /// The subject.
  final String? subject;

  /// The anchor rectangle.
  final Rect? anchor;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.toast`.
final class ToastCall extends NativeUICall {
  /// Creates the call.
  const new(
    this.message, {
    required this.style,
    required this.long,
    this.actionTitle,
    this.position,
    this.offset = 0,
    this.queue = false,
    this.theme,
  });

  /// The requested edge, or `null` for the platform default.
  final NativeToastPosition? position;

  /// The distance from that edge in logical pixels.
  final double offset;

  /// Whether it waits for the visible toast.
  final bool queue;

  /// The message.
  final String message;

  /// The style.
  final NativeToastStyle style;

  /// Whether the long duration was requested.
  final bool long;

  /// The action title.
  final String? actionTitle;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.showLoading`.
final class ShowLoadingCall extends NativeUICall {
  /// Creates the call.
  const new({
    this.message,
    this.timeout = defaultLoadingTimeout,
    this.cancellable = false,
    this.onEnd,
    this.theme,
  });

  /// The message.
  final String? message;

  /// The timeout, or `null` for none.
  final Duration? timeout;

  /// Whether Cancel is offered.
  final bool cancellable;

  /// The callback for a timeout or cancel.
  final void Function(NativeLoadingEnd reason)? onEnd;

  @override
  final NativeUITheme? theme;
}

/// `NativeUI.hideLoading`.
final class HideLoadingCall extends NativeUICall {
  /// Creates the call.
  const new();
}

/// `NativeUI.haptic`.
final class HapticCall extends NativeUICall {
  /// Creates the call.
  const new(this.type);

  /// The haptic that was played.
  final NativeHaptic type;
}

/// `NativeUI.requestReview`.
final class ReviewCall extends NativeUICall {
  /// Creates the call.
  const new();
}
