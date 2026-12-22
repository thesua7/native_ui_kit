/// Truly native dialogs, sheets, pickers, toasts, haptics and more, backed by a
/// standalone Swift and Kotlin core.
///
/// ```dart
/// final index = await NativeUI.alert(
///   title: 'Delete photo?',
///   actions: const [
///     DialogAction('Cancel', style: ActionStyle.cancel),
///     DialogAction('Delete', style: ActionStyle.destructive),
///   ],
/// );
/// ```
library;

export 'src/models/dialog_action.dart';
export 'src/models/feedback.dart';
export 'src/models/native_menu_item.dart';
export 'src/models/native_ui_theme.dart';
export 'src/models/presentation_policy.dart';
export 'src/native_ui.dart';
export 'src/native_ui_cancel_token.dart';
export 'src/native_ui_exception.dart';
export 'src/native_ui_platform.dart';
export 'src/pigeon_native_ui.dart';
export 'src/text_input_rules.dart';
export 'src/unsupported_native_ui.dart';
