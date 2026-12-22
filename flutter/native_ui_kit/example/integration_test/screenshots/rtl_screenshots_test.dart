import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

/// Shows each component and prints `SHOT:<name>` so a host script can take a
/// device screenshot. Skipped unless run with `--dart-define=SCREENSHOTS=true`
/// (the device language decides the direction, e.g. Arabic for RTL).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('SCREENSHOTS');

  Future<void> shot(String name, Future<Object?> Function() show) async {
    final pending = show().then<Object?>((value) => value);
    await Future<void>.delayed(const Duration(seconds: 2));
    // The host script waits for this line to take the screenshot.
    // ignore: avoid_print
    print('SHOT:$name');
    await Future<void>.delayed(const Duration(seconds: 3));
    await NativeUI.dismissAll();
    await NativeUI.hideLoading();
    await pending.timeout(const Duration(seconds: 5), onTimeout: () => null);
    await Future<void>.delayed(const Duration(seconds: 1));
  }

  testWidgets('RTL screenshots', skip: !enabled, (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: SizedBox.expand()),
      ),
    );
    // Lets the host script switch the app's language (Android per-app locale).
    // ignore: avoid_print, the host script reads this line.
    print('READY');
    await Future<void>.delayed(const Duration(seconds: 4));
    await shot(
      'alert',
      () => NativeUI.alert(
        title: 'حذف الصورة؟',
        message: 'لا يمكن التراجع عن هذا الإجراء.',
        actions: const [
          DialogAction('إلغاء', style: ActionStyle.cancel),
          DialogAction('حذف', style: ActionStyle.destructive),
        ],
      ),
    );
    await shot(
      'action_sheet',
      () => NativeUI.actionSheet(
        title: 'الصورة',
        items: const [
          NativeMenuItem(
            'مشاركة',
            iosIcon: 'square.and.arrow.up',
            androidIcon: 'share',
          ),
          NativeMenuItem('حذف', destructive: true, iosIcon: 'trash'),
        ],
      ),
    );
    await shot(
      'text_input',
      () => NativeUI.textInput(
        title: 'إعادة التسمية',
        label: 'الاسم',
        initialText: 'عطلة',
        maxLength: 20,
      ),
    );
    await shot(
      'context_menu',
      () => NativeUI.contextMenu(
        items: const [NativeMenuItem('نسخ'), NativeMenuItem('لصق')],
        anchor: const Rect.fromLTWH(120, 300, 140, 44),
      ),
    );
    await shot('date_picker', NativeUI.datePicker);
    await shot('time_picker', NativeUI.timePicker);
    await shot('date_range_picker', NativeUI.dateRangePicker);
    await shot(
      'toast',
      () => NativeUI.toast(
        'تم حذف الرسالة',
        style: NativeToastStyle.success,
        actionTitle: 'تراجع',
      ),
    );
    await shot('loading', () async {
      await NativeUI.showLoading(message: 'جارٍ الحفظ');
      return null;
    });
  });
}
