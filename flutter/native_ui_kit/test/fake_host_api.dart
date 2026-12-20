import 'package:flutter/services.dart';
import 'package:native_ui_kit/src/messages.g.dart';

/// A scripted [NativeUIHostApi] that records every message it receives.
class FakeHostApi extends NativeUIHostApi {
  new() : super(binaryMessenger: null);

  final List<Object> messages = [];
  Object? nextResult;
  PlatformException? nextError;

  Future<T> _answer<T>(Object message) async {
    messages.add(message);
    final error = nextError;
    if (error != null) throw error;
    return nextResult as T;
  }

  @override
  Future<void> configure(ThemeMessage theme, PolicyMessage policy) =>
      _answer<void>([theme, policy]);

  @override
  Future<void> dismissAll() => _answer<void>('dismissAll');

  @override
  Future<int?> showAlert(AlertMessage request) => _answer<int?>(request);

  @override
  Future<int?> showActionSheet(ActionSheetMessage request) =>
      _answer<int?>(request);

  @override
  Future<String?> showTextInput(TextInputMessage request) =>
      _answer<String?>(request);

  @override
  Future<int?> showContextMenu(ContextMenuMessage request) =>
      _answer<int?>(request);

  @override
  Future<DateMessage?> showDatePicker(DatePickerMessage request) =>
      _answer<DateMessage?>(request);

  @override
  Future<TimeMessage?> showTimePicker(TimePickerMessage request) =>
      _answer<TimeMessage?>(request);

  @override
  Future<DateRangeMessage?> showDateRangePicker(
    DateRangePickerMessage request,
  ) => _answer<DateRangeMessage?>(request);
}
