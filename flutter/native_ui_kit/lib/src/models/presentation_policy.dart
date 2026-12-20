/// What happens when a modal is requested while another one is visible.
///
/// ```dart
/// await NativeUI.configure(theme, policy: PresentationPolicy.reject);
/// ```
enum PresentationPolicy {
  /// Wait until the visible modal closes, then show the new one (default).
  queue,

  /// Dismiss the visible modal (it returns `null`) and show the new one.
  replace,

  /// Throw a `NativeUIException` with code `busy`.
  reject,
}
