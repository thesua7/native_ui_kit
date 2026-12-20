/// Checks the text input rules that can be checked without the platform.
///
/// Returns why the rules are invalid, or `null` if they are fine. The regex
/// syntax is checked natively (ICU on iOS, Java on Android), not here.
/// `NativeUI.textInput` and `FakeNativeUI` both use this, so tests reject the
/// same arguments the platform does.
String? checkTextInputRules({
  required bool required,
  String? requiredError,
  int? minLength,
  int? maxLength,
}) {
  if (required && (requiredError == null || requiredError.trim().isEmpty)) {
    return 'requiredError must not be empty when required is set.';
  }
  if (minLength != null && minLength < 0) {
    return 'minLength must not be negative.';
  }
  if (minLength != null && maxLength != null && minLength > maxLength) {
    return 'minLength is greater than maxLength.';
  }
  return null;
}
