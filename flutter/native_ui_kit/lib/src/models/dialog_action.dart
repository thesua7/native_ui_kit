import 'package:flutter/foundation.dart';

/// Role of a dialog button.
enum ActionStyle {
  /// A regular choice.
  normal,

  /// Closes without a choice; the call returns `null`.
  cancel,

  /// A destructive choice, shown in red.
  destructive,
}

/// A button in an alert.
///
/// ```dart
/// const DialogAction('Delete', style: ActionStyle.destructive);
/// ```
@immutable
class DialogAction {
  /// Creates a button.
  const new(this.title, {this.style = ActionStyle.normal});

  /// The button label.
  final String title;

  /// The button role.
  final ActionStyle style;

  @override
  bool operator ==(Object other) =>
      other is DialogAction && other.title == title && other.style == style;

  @override
  int get hashCode => Object.hash(title, style);

  @override
  String toString() => 'DialogAction($title, ${style.name})';
}
