import 'package:flutter/services.dart';
import 'package:native_ui_kit/src/messages.g.dart';

/// A scripted [NativeUIHostApi] that records every message it receives.
class FakeHostApi extends NativeUIHostApi {
  FakeHostApi() : super(binaryMessenger: null);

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
}
