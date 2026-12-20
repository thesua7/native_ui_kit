/// Why a native UI call failed. Cancelling is never an error: it returns
/// `null`.
enum NativeUIErrorCode {
  /// The request contains an invalid value.
  invalidArgument('invalid_argument'),

  /// No window or activity is available to present from.
  noPresenter('no_presenter'),

  /// The app is in the background, so UI is not presented.
  appInBackground('app_in_background'),

  /// Another modal is visible and the policy is `PresentationPolicy.reject`.
  busy('busy'),

  /// The feature is not available on this platform, OS version or host.
  unsupported('unsupported'),

  /// An unexpected error from the platform.
  unknown('unknown');

  new(this.value);

  /// The wire value shared with the native core.
  final String value;

  /// Returns the code for [value], or [unknown].
  static NativeUIErrorCode fromValue(String value) =>
      values.firstWhere((code) => code.value == value, orElse: () => unknown);
}

/// A typed failure from a native UI call.
///
/// ```dart
/// try {
///   await NativeUI.alert(title: '');
/// } on NativeUIException catch (error) {
///   assert(error.code == NativeUIErrorCode.invalidArgument);
/// }
/// ```
class NativeUIException implements Exception {
  /// Creates an exception.
  const new(this.code, this.message);

  /// The error code.
  final NativeUIErrorCode code;

  /// A developer-facing explanation. It never contains user input.
  final String message;

  @override
  String toString() => 'NativeUIException(${code.value}): $message';
}
