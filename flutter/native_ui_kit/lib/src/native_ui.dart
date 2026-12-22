import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show DateTimeRange, TimeOfDay;
import 'package:native_ui_kit/src/models/dialog_action.dart';
import 'package:native_ui_kit/src/models/feedback.dart';
import 'package:native_ui_kit/src/models/native_menu_item.dart';
import 'package:native_ui_kit/src/models/native_ui_theme.dart';
import 'package:native_ui_kit/src/models/presentation_policy.dart';
import 'package:native_ui_kit/src/native_ui_cancel_token.dart';
import 'package:native_ui_kit/src/native_ui_platform.dart';
import 'package:native_ui_kit/src/pigeon_native_ui.dart';
import 'package:native_ui_kit/src/unsupported_native_ui.dart';

/// Shows truly native UI. All methods are static and forward to [instance].
///
/// ```dart
/// final index = await NativeUI.alert(title: 'Saved', message: 'All done.');
/// ```
abstract final class NativeUI {
  static final NativeUIPlatform _platform = isSupportedPlatform
      ? PigeonNativeUI()
      : const UnsupportedNativeUI();

  /// Whether this platform has native UI (iOS and Android). Elsewhere (web,
  /// desktop) every modal call throws `NativeUIErrorCode.unsupported`, and
  /// `dismissAll`, `hideLoading` and `haptic` do nothing.
  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);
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
    NativeUICancelToken? cancelToken,
  }) => instance.alert(
    title: title,
    message: message,
    actions: actions,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows an action sheet (`UIAlertController(.actionSheet)` on iOS, a
  /// popover on iPad; a Material 3 bottom sheet on Android).
  ///
  /// Returns the index in [items] of the chosen item, or `null` on cancel.
  /// Pass [anchor] (see [anchorOf]) to point the iPad popover at a widget.
  ///
  /// ```dart
  /// final index = await NativeUI.actionSheet(
  ///   title: 'Photo',
  ///   items: const [
  ///     NativeMenuItem('Share', iosIcon: 'square.and.arrow.up'),
  ///     NativeMenuItem('Delete', destructive: true),
  ///   ],
  ///   anchor: NativeUI.anchorOf(context),
  /// );
  /// ```
  static Future<int?> actionSheet({
    required List<NativeMenuItem> items,
    String? title,
    String? message,
    String? cancelTitle,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.actionSheet(
    items: items,
    title: title,
    message: message,
    cancelTitle: cancelTitle,
    anchor: anchor,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows a dialog with one text field (`UIAlertController` + `UITextField`
  /// on iOS, `TextInputLayout` in a Material dialog on Android).
  ///
  /// Returns the entered text, or `null` on cancel. [secure] hides the text;
  /// on Android it also blocks screenshots of the dialog (`FLAG_SECURE`).
  /// [maxLength] limits the number of characters as users see them (an emoji
  /// or a Bengali conjunct counts as one; paste included, IME composition is
  /// never cut). [label] names the field (Android floating label; on iOS the
  /// alert title is the label, so it is only the placeholder fallback).
  /// [contentType] turns on AutoFill / autofill, password managers and the
  /// right autocorrect and capitalisation. Number and decimal input is
  /// filtered and returned with ASCII digits and `.` as the decimal separator.
  ///
  /// Optional validation runs natively, in this order: [required]
  /// (whitespace-only counts as empty), [minLength], then [pattern] (a regex
  /// the whole text must match; ICU syntax on iOS, Java on Android). The first
  /// error shows after a typing pause or a submit attempt, never on the first
  /// keystroke, and then updates live. On Android OK stays enabled and an
  /// invalid submit keeps the dialog open; iOS alerts close on any tap, so OK
  /// is disabled while invalid and the error shows under the message.
  /// If [required] is `false`, empty text is valid. Invalid rules (a bad
  /// regex, a negative [minLength], [minLength] above [maxLength], or
  /// [required] without [requiredError]) throw
  /// `NativeUIErrorCode.invalidArgument` before anything is shown.
  ///
  /// [cancelToken] closes it from Dart (it then returns `null`); every modal
  /// call takes one.
  ///
  /// ```dart
  /// final name = await NativeUI.textInput(
  ///   title: 'Rename',
  ///   initialText: 'Holiday',
  ///   maxLength: 30,
  ///   required: true,
  ///   requiredError: 'Enter a name',
  /// );
  /// ```
  static Future<String?> textInput({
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
  }) => instance.textInput(
    title: title,
    message: message,
    placeholder: placeholder,
    initialText: initialText,
    keyboard: keyboard,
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
    contentType: contentType,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows a system menu anchored to [anchor] (`UIEditMenuInteraction` on
  /// iOS 16+, a Material 3 `PopupMenu` on Android).
  ///
  /// Returns the index in [items] of the chosen item, or `null` when the menu
  /// is dismissed.
  ///
  /// ```dart
  /// onLongPress: () async {
  ///   final index = await NativeUI.contextMenu(
  ///     items: const [NativeMenuItem('Copy'), NativeMenuItem('Paste')],
  ///     anchor: NativeUI.anchorOf(context)!,
  ///   );
  /// },
  /// ```
  static Future<int?> contextMenu({
    required List<NativeMenuItem> items,
    required Rect anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.contextMenu(items: items, anchor: anchor, theme: theme);

  /// Shows the platform date picker and returns the chosen day at local
  /// midnight, or `null` if the user cancels.
  ///
  /// iOS shows a graphical SwiftUI `DatePicker` in a sheet; Android shows a
  /// `MaterialDatePicker` (the host activity must be a
  /// `FlutterFragmentActivity`, otherwise this throws
  /// `NativeUIErrorCode.unsupported`). Only the day of [initialDate],
  /// [firstDate] and [lastDate] is used.
  ///
  /// ```dart
  /// final day = await NativeUI.datePicker(
  ///   firstDate: DateTime.now(),
  ///   lastDate: DateTime(2030),
  /// );
  /// ```
  static Future<DateTime?> datePicker({
    String? title,
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.datePicker(
    title: title,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows the platform time picker and returns the chosen time, or `null`
  /// if the user cancels.
  ///
  /// [use24HourFormat] forces a 24-hour (`true`) or 12-hour (`false`)
  /// clock; `null` follows the device setting.
  ///
  /// ```dart
  /// final time = await NativeUI.timePicker(
  ///   initialTime: const TimeOfDay(hour: 9, minute: 0),
  /// );
  /// ```
  static Future<TimeOfDay?> timePicker({
    String? title,
    TimeOfDay? initialTime,
    bool? use24HourFormat,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.timePicker(
    title: title,
    initialTime: initialTime,
    use24HourFormat: use24HourFormat,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows the platform date range picker and returns the chosen range
  /// (days at local midnight), or `null` if the user cancels.
  ///
  /// iOS shows start and end pickers in a sheet; Android shows a
  /// full-screen `MaterialDatePicker` range picker.
  ///
  /// ```dart
  /// final range = await NativeUI.dateRangePicker(title: 'Trip');
  /// ```
  static Future<DateTimeRange?> dateRangePicker({
    String? title,
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.dateRangePicker(
    title: title,
    initialRange: initialRange,
    firstDate: firstDate,
    lastDate: lastDate,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows the system share sheet (`UIActivityViewController` /
  /// `Intent.createChooser`) and returns the chosen target, or `null` when
  /// the sheet is dismissed.
  ///
  /// The result is the activity type on iOS (for example
  /// `com.apple.UIKit.activity.CopyToPasteboard`) and the package name of
  /// the chosen app on Android. [files] are absolute paths; Android shares
  /// them through the plugin's own `FileProvider` with temporary read
  /// grants. On iPad the sheet points at [anchor] (see [anchorOf]).
  ///
  /// ```dart
  /// await NativeUI.share(
  ///   text: 'Look at this',
  ///   url: Uri.parse('https://flutter.dev'),
  ///   anchor: NativeUI.anchorOf(context),
  /// );
  /// ```
  static Future<String?> share({
    String? text,
    Uri? url,
    List<String> files = const [],
    String? mimeType,
    String? subject,
    Rect? anchor,
    NativeUITheme? theme,
    NativeUICancelToken? cancelToken,
  }) => instance.share(
    text: text,
    url: url,
    files: files,
    mimeType: mimeType,
    subject: subject,
    anchor: anchor,
    theme: theme,
    cancelToken: cancelToken,
  );

  /// Shows a short message and returns `true` if [actionTitle] was tapped.
  ///
  /// iOS shows a banner in its own window (top by default); Android shows a
  /// Material 3 Snackbar (bottom by default) that stays clear of the system
  /// bars, the cutout and the keyboard. [position] picks the edge and [offset]
  /// adds logical pixels from it, e.g. to clear a bottom navigation bar.
  ///
  /// It shows for 4 s, or 10 s when [long] or with an action; with a screen
  /// reader on, a toast with an action waits until it is used or dismissed.
  /// A new toast replaces the visible one (which completes with `false`)
  /// unless [queue] is `true`.
  ///
  /// ```dart
  /// final undo = await NativeUI.toast('Message deleted', actionTitle: 'Undo');
  /// ```
  static Future<bool> toast(
    String message, {
    NativeToastStyle style = NativeToastStyle.info,
    bool long = false,
    String? actionTitle,
    NativeToastPosition? position,
    double offset = 0,
    bool queue = false,
    NativeUITheme? theme,
  }) => instance.toast(
    message,
    style: style,
    long: long,
    actionTitle: actionTitle,
    position: position,
    offset: offset,
    queue: queue,
    theme: theme,
  );

  /// Shows a blocking progress overlay until [hideLoading]. Calling it again
  /// only updates the message. [dismissAll] also hides it.
  ///
  /// It appears after a 300 ms grace time (fast work never flashes it) and,
  /// once visible, stays at least 500 ms. It closes on its own after
  /// [timeout] (30 s by default; `null` waits for [hideLoading]) so a missed
  /// hide never locks the app. [cancellable] adds a Cancel button (and
  /// Android back). [onEnd] reports a timeout or a cancel. While a modal is
  /// visible the overlay steps aside and comes back afterwards.
  ///
  /// ```dart
  /// await NativeUI.showLoading(
  ///   message: 'Saving',
  ///   onEnd: (reason) => showRetry(),
  /// );
  /// try {
  ///   await save();
  /// } finally {
  ///   await NativeUI.hideLoading();
  /// }
  /// ```
  static Future<void> showLoading({
    String? message,
    Duration? timeout = defaultLoadingTimeout,
    bool cancellable = false,
    void Function(NativeLoadingEnd reason)? onEnd,
    NativeUITheme? theme,
  }) => instance.showLoading(
    message: message,
    timeout: timeout,
    cancellable: cancellable,
    onEnd: onEnd,
    theme: theme,
  );

  /// Hides the progress overlay shown by [showLoading], if any.
  static Future<void> hideLoading() => instance.hideLoading();

  /// Plays system haptic feedback. It follows the user's haptics setting and
  /// needs no permission.
  ///
  /// ```dart
  /// await NativeUI.haptic(NativeHaptic.success);
  /// ```
  static Future<void> haptic(NativeHaptic type) => instance.haptic(type);

  /// Asks the store for the in-app review prompt (StoreKit / Play In-App
  /// Review). The store decides whether it actually appears, so never call
  /// it from a button. Returns `false` when the flow is unavailable, for
  /// example on an Android device without Google Play.
  static Future<bool> requestReview() => instance.requestReview();

  /// The global rectangle, in logical pixels, of the widget that owns
  /// [context], for use as an `anchor`. Returns `null` before layout.
  ///
  /// ```dart
  /// final anchor = NativeUI.anchorOf(context);
  /// ```
  static Rect? anchorOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
