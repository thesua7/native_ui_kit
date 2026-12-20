/// Visual style of a toast.
enum NativeToastStyle {
  /// A neutral message.
  info,

  /// A completed action.
  success,

  /// A failure.
  error,
}

/// Kinds of haptic feedback. They follow the user's system haptics setting.
enum NativeHaptic {
  /// A light tap.
  light,

  /// A medium tap.
  medium,

  /// A heavy tap.
  heavy,

  /// A selection change, e.g. a picker tick.
  selection,

  /// A task succeeded.
  success,

  /// A warning.
  warning,

  /// A task failed.
  error,
}
