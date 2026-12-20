import 'package:material_ui/material_ui.dart';

/// Light / dark choice for native UI.
enum NativeUIAppearance {
  /// Follow the host app (default).
  system,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// Visual overrides for native UI. Every field is optional and inherits from
/// the host app. The app's own native theme is never changed.
///
/// ```dart
/// NativeUI.configure(NativeUITheme.fromFlutter(Theme.of(context)));
/// ```
@immutable
class NativeUITheme {
  /// Creates a theme. The default inherits everything from the host app.
  const new({this.tintColor, this.appearance = NativeUIAppearance.system});

  /// Uses the Flutter theme's primary color and brightness.
  factory fromFlutter(ThemeData theme) => NativeUITheme(
    tintColor: theme.colorScheme.primary,
    appearance: theme.brightness == Brightness.dark
        ? NativeUIAppearance.dark
        : NativeUIAppearance.light,
  );

  /// Accent color for buttons and selection.
  final Color? tintColor;

  /// Light / dark override.
  final NativeUIAppearance appearance;

  @override
  bool operator ==(Object other) =>
      other is NativeUITheme &&
      other.tintColor == tintColor &&
      other.appearance == appearance;

  @override
  int get hashCode => Object.hash(tintColor, appearance);
}
