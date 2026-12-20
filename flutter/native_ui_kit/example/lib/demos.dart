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
  Demo(
    'sheet',
    'Action sheet',
    (context) => NativeUI.actionSheet(
      title: 'Photo',
      message: 'Choose what to do with this photo.',
      items: const [
        NativeMenuItem(
          'Share',
          iosIcon: 'square.and.arrow.up',
          androidIcon: 'ic_share',
        ),
        NativeMenuItem('Duplicate', iosIcon: 'plus.square.on.square'),
        NativeMenuItem(
          'Delete',
          iosIcon: 'trash',
          androidIcon: 'ic_delete',
          destructive: true,
        ),
      ],
      anchor: NativeUI.anchorOf(context),
    ),
  ),
  Demo(
    'input',
    'Text input',
    (_) => NativeUI.textInput(
      title: 'Rename album',
      message: 'Up to 20 characters.',
      placeholder: 'Album name',
      initialText: 'Holiday',
      maxLength: 20,
      confirmTitle: 'Rename',
    ),
  ),
  Demo(
    'password',
    'Secure text input',
    (_) => NativeUI.textInput(
      title: 'Enter PIN',
      placeholder: 'PIN',
      keyboard: NativeKeyboardType.number,
      secure: true,
      maxLength: 6,
    ),
  ),
  Demo(
    'menu',
    'Context menu (anchored to this row)',
    (context) => NativeUI.contextMenu(
      items: const [
        NativeMenuItem('Copy', iosIcon: 'doc.on.doc'),
        NativeMenuItem('Paste', iosIcon: 'doc.on.clipboard'),
        NativeMenuItem('Delete', iosIcon: 'trash', destructive: true),
      ],
      anchor: NativeUI.anchorOf(context)!,
    ),
  ),
  Demo(
    'date',
    'Date picker (next 90 days)',
    (_) => NativeUI.datePicker(
      title: 'Delivery date',
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    ),
  ),
  Demo(
    'time',
    'Time picker (24-hour)',
    (_) => NativeUI.timePicker(
      title: 'Reminder',
      initialTime: const TimeOfDay(hour: 9, minute: 30),
      use24HourFormat: true,
    ),
  ),
  Demo(
    'time12',
    'Time picker (12-hour)',
    (_) => NativeUI.timePicker(
      initialTime: const TimeOfDay(hour: 18, minute: 45),
      use24HourFormat: false,
    ),
  ),
  Demo(
    'range',
    'Date range picker',
    (_) => NativeUI.dateRangePicker(title: 'Trip dates'),
  ),
];
