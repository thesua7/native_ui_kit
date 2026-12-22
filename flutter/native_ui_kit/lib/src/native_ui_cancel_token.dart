/// Closes native UI from Dart, for example when the screen that asked for it
/// goes away.
///
/// Pass the same token to any number of calls; [cancel] closes those still
/// visible or queued, and they return `null`. A call made with an already
/// cancelled token returns `null` without showing anything.
///
/// ```dart
/// final _token = NativeUICancelToken();
///
/// @override
/// void dispose() {
///   _token.cancel();
///   super.dispose();
/// }
///
/// final index = await NativeUI.alert(title: 'Retry?', cancelToken: _token);
/// ```
class NativeUICancelToken {
  final _listeners = <void Function()>{};
  bool _cancelled = false;

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Closes every call that uses this token. Safe to call more than once.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final listeners = _listeners.toList();
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }

  /// Runs [onCancel] when the token is cancelled; returns a function that
  /// removes it. For platform implementations.
  void Function() addListener(void Function() onCancel) {
    _listeners.add(onCancel);
    return () => _listeners.remove(onCancel);
  }
}
