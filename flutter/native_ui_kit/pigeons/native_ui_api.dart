import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'native_ui_kit',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/io/github/thesua7/nativeuikit/flutter/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'io.github.thesua7.nativeuikit.flutter',
    ),
    swiftOut: 'ios/native_ui_kit/Sources/native_ui_kit/Messages.g.swift',
  ),
)
enum ActionStyleMessage { normal, cancel, destructive }

enum AppearanceMessage { system, light, dark }

enum PolicyMessage { queue, replace, reject }

enum KeyboardMessage { text, email, number, decimal, phone, url }

enum ContentTypeMessage {
  username,
  password,
  newPassword,
  oneTimeCode,
  email,
  phone,
  name,
  givenName,
  familyName,
  url,
  postalCode,
}

enum ToastPositionMessage { top, bottom }

enum LoadingEndMessage { timedOut, cancelled }

class ThemeMessage {
  ThemeMessage({required this.appearance, this.tintArgb});

  int? tintArgb;
  AppearanceMessage appearance;
}

class DialogActionMessage {
  DialogActionMessage({required this.title, required this.style});

  String title;
  ActionStyleMessage style;
}

class AlertMessage {
  AlertMessage({required this.actions, this.title, this.message, this.theme});

  String? title;
  String? message;
  List<DialogActionMessage> actions;
  ThemeMessage? theme;
}

class RectMessage {
  RectMessage({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  double x;
  double y;
  double width;
  double height;
}

class MenuItemMessage {
  MenuItemMessage({
    required this.title,
    required this.destructive,
    this.iosIcon,
    this.androidIcon,
  });

  String title;
  String? iosIcon;
  String? androidIcon;
  bool destructive;
}

class ActionSheetMessage {
  ActionSheetMessage({
    required this.items,
    this.title,
    this.message,
    this.cancelTitle,
    this.anchor,
    this.theme,
  });

  String? title;
  String? message;
  List<MenuItemMessage> items;
  String? cancelTitle;
  RectMessage? anchor;
  ThemeMessage? theme;
}

class TextInputMessage {
  TextInputMessage({
    required this.keyboard,
    required this.secure,
    this.title,
    this.message,
    this.placeholder,
    this.initialText,
    this.maxLength,
    this.confirmTitle,
    this.cancelTitle,
    this.theme,
    this.required = false,
    this.requiredError,
    this.minLength,
    this.minLengthError,
    this.pattern,
    this.patternError,
    this.label,
    this.contentType,
  });

  String? title;
  String? message;
  String? placeholder;
  String? initialText;
  KeyboardMessage keyboard;
  bool secure;
  int? maxLength;
  String? confirmTitle;
  String? cancelTitle;
  ThemeMessage? theme;
  bool required;
  String? requiredError;
  int? minLength;
  String? minLengthError;
  String? pattern;
  String? patternError;
  String? label;
  ContentTypeMessage? contentType;
}

class ContextMenuMessage {
  ContextMenuMessage({required this.items, required this.anchor, this.theme});

  List<MenuItemMessage> items;
  RectMessage anchor;
  ThemeMessage? theme;
}

class DateMessage {
  DateMessage({required this.year, required this.month, required this.day});

  int year;
  int month;
  int day;
}

class TimeMessage {
  TimeMessage({required this.hour, required this.minute});

  int hour;
  int minute;
}

class DateRangeMessage {
  DateRangeMessage({required this.start, required this.end});

  DateMessage start;
  DateMessage end;
}

class DatePickerMessage {
  DatePickerMessage({this.title, this.initial, this.minimum, this.maximum, this.theme});

  String? title;
  DateMessage? initial;
  DateMessage? minimum;
  DateMessage? maximum;
  ThemeMessage? theme;
}

class TimePickerMessage {
  TimePickerMessage({this.title, this.initial, this.use24Hour, this.theme});

  String? title;
  TimeMessage? initial;
  bool? use24Hour;
  ThemeMessage? theme;
}

class DateRangePickerMessage {
  DateRangePickerMessage({this.title, this.initial, this.minimum, this.maximum, this.theme});

  String? title;
  DateRangeMessage? initial;
  DateMessage? minimum;
  DateMessage? maximum;
  ThemeMessage? theme;
}

enum ToastStyleMessage { info, success, error }

enum HapticMessage { light, medium, heavy, selection, success, warning, error }

class ShareMessage {
  ShareMessage({
    required this.files,
    this.text,
    this.url,
    this.mimeType,
    this.subject,
    this.anchor,
    this.theme,
  });

  String? text;
  String? url;
  List<String> files;
  String? mimeType;
  String? subject;
  RectMessage? anchor;
  ThemeMessage? theme;
}

class ToastMessage {
  ToastMessage({
    required this.message,
    required this.style,
    required this.long,
    this.actionTitle,
    this.theme,
    this.position,
    this.offset = 0,
    this.queues = false,
  });

  String message;
  ToastStyleMessage style;
  bool long;
  String? actionTitle;
  ThemeMessage? theme;
  ToastPositionMessage? position;
  double offset;
  bool queues;
}

class LoadingOptionsMessage {
  LoadingOptionsMessage({this.timeoutMs, this.cancellable = false});

  /// `null` waits for hideLoading.
  int? timeoutMs;
  bool cancellable;
}

@HostApi()
abstract class NativeUIHostApi {
  void configure(ThemeMessage theme, PolicyMessage policy);

  void dismissAll();

  /// Closes one request started with `requestId`; it returns `null`.
  void cancelRequest(String requestId);

  @async
  int? showAlert(AlertMessage request, String? requestId);

  @async
  int? showActionSheet(ActionSheetMessage request, String? requestId);

  @async
  String? showTextInput(TextInputMessage request, String? requestId);

  @async
  int? showContextMenu(ContextMenuMessage request, String? requestId);

  @async
  DateMessage? showDatePicker(DatePickerMessage request, String? requestId);

  @async
  TimeMessage? showTimePicker(TimePickerMessage request, String? requestId);

  @async
  DateRangeMessage? showDateRangePicker(DateRangePickerMessage request, String? requestId);

  @async
  String? share(ShareMessage request, String? requestId);

  @async
  bool showToast(ToastMessage request);

  @async
  void showLoading(String? message, ThemeMessage? theme, LoadingOptionsMessage options);

  void hideLoading();

  void haptic(HapticMessage type);

  @async
  bool requestReview();
}

/// Events from the native side.
@FlutterApi()
abstract class NativeUIFlutterApi {
  /// The loading HUD closed on its own (timeout) or by the user (cancel).
  void onLoadingEnd(LoadingEndMessage reason);
}
