import 'dart:async';

import 'package:flutter/services.dart';
import 'package:native_ui_kit/src/messages.g.dart';

/// A scripted [NativeUIHostApi] that records every message it receives.
class FakeHostApi extends NativeUIHostApi {
  new() : super(binaryMessenger: null);

  final List<Object> messages = [];

  /// Request ids passed with modal calls (null when no cancel token).
  final List<String?> requestIds = [];

  /// Ids passed to cancelRequest.
  final List<String> cancelled = [];

  /// When true, modal calls with an id wait until cancelRequest.
  bool holdModals = false;
  final Map<String, Completer<Object?>> _pending = {};

  Future<T> _modal<T>(Object message, String? requestId) async {
    requestIds.add(requestId);
    if (holdModals && requestId != null) {
      messages.add(message);
      final completer = Completer<Object?>();
      _pending[requestId] = completer;
      return await completer.future as T;
    }
    return await _answer<T>(message);
  }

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
  Future<int?> showAlert(AlertMessage request, String? requestId) =>
      _modal<int?>(request, requestId);

  @override
  Future<int?> showActionSheet(ActionSheetMessage request, String? requestId) =>
      _modal<int?>(request, requestId);

  @override
  Future<String?> showTextInput(TextInputMessage request, String? requestId) =>
      _modal<String?>(request, requestId);

  @override
  Future<int?> showContextMenu(ContextMenuMessage request, String? requestId) =>
      _modal<int?>(request, requestId);

  @override
  Future<DateMessage?> showDatePicker(
    DatePickerMessage request,
    String? requestId,
  ) => _modal<DateMessage?>(request, requestId);

  @override
  Future<TimeMessage?> showTimePicker(
    TimePickerMessage request,
    String? requestId,
  ) => _modal<TimeMessage?>(request, requestId);

  @override
  Future<DateRangeMessage?> showDateRangePicker(
    DateRangePickerMessage request,
    String? requestId,
  ) => _modal<DateRangeMessage?>(request, requestId);

  @override
  Future<String?> share(ShareMessage request, String? requestId) =>
      _modal<String?>(request, requestId);

  @override
  Future<bool> showToast(ToastMessage request) => _answer<bool>(request);

  @override
  Future<void> showLoading(
    String? message,
    ThemeMessage? theme,
    LoadingOptionsMessage options,
  ) => _answer<void>(['showLoading', message, options]);

  @override
  Future<void> cancelRequest(String requestId) async {
    cancelled.add(requestId);
    final pending = _pending.remove(requestId);
    pending?.complete(null);
  }

  @override
  Future<void> hideLoading() => _answer<void>('hideLoading');

  @override
  Future<void> haptic(HapticMessage type) => _answer<void>(type);

  @override
  Future<bool> requestReview() => _answer<bool>('requestReview');
}
