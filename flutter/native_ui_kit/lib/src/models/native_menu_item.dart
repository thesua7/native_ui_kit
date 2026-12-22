import 'package:flutter/foundation.dart';

/// A choice in an action sheet or context menu.
///
/// ```dart
/// const NativeMenuItem(
///   'Delete',
///   iosIcon: 'trash',
///   androidIcon: 'ic_delete',
///   destructive: true,
/// );
/// ```
@immutable
class NativeMenuItem {
  /// Creates an item.
  const new(
    this.title, {
    this.iosIcon,
    this.androidIcon,
    this.destructive = false,
  });

  /// The label.
  final String title;

  /// SF Symbol name shown on iOS where the system UI supports icons
  /// (context menus; `UIAlertController` action sheets have no icons).
  final String? iosIcon;

  /// Name of a drawable resource in the Android app, e.g. `ic_delete`.
  final String? androidIcon;

  /// Shows the item in the destructive (red) style.
  final bool destructive;

  @override
  bool operator ==(Object other) =>
      other is NativeMenuItem &&
      other.title == title &&
      other.iosIcon == iosIcon &&
      other.androidIcon == androidIcon &&
      other.destructive == destructive;

  @override
  int get hashCode => Object.hash(title, iosIcon, androidIcon, destructive);

  @override
  String toString() => 'NativeMenuItem($title)';
}

/// Keyboard layout for text input dialogs.
enum NativeKeyboardType {
  /// Plain text with sentence capitalization.
  text,

  /// Email address keyboard.
  email,

  /// Digits only.
  number,

  /// Digits and a decimal separator.
  decimal,

  /// Phone number pad.
  phone,

  /// URL keyboard.
  url,
}

/// What a text field holds, so AutoFill / autofill, password managers and the
/// keyboard can help (for example, suggest a saved email or an SMS code).
enum NativeContentType {
  /// An account name.
  username,

  /// An existing password.
  password,

  /// A new password (managers may suggest a strong one).
  newPassword,

  /// A one-time code, e.g. from SMS.
  oneTimeCode,

  /// An email address.
  email,

  /// A phone number.
  phone,

  /// A full name.
  name,

  /// A given (first) name.
  givenName,

  /// A family (last) name.
  familyName,

  /// A web address.
  url,

  /// A postal code.
  postalCode,
}
