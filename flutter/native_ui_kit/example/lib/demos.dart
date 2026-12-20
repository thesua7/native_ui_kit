import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

/// One component demo: a label and the call it makes.
class Demo {
  const new(this.id, this.title, this.run);

  final String id;
  final String title;
  final Future<Object?> Function(BuildContext context) run;
}

final demos = <Demo>[
  Demo(
    'alert',
    'Alert',
    (_) => NativeUI.alert(
      title: 'Delete photo?',
      message: 'This photo will be removed from all your devices.',
      actions: const [
        DialogAction('Cancel', style: ActionStyle.cancel),
        DialogAction('Delete', style: ActionStyle.destructive),
      ],
    ),
  ),
  Demo(
    'confirm3',
    'Alert with three choices',
    (_) => NativeUI.alert(
      title: 'Save changes?',
      actions: const [
        DialogAction('Save'),
        DialogAction("Don't Save", style: ActionStyle.destructive),
        DialogAction('Cancel', style: ActionStyle.cancel),
      ],
    ),
  ),
];
