import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit_example/demo_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the semantics tree on so UI automation (and screen readers) can
  // always read the demo list and result log.
  SemanticsBinding.instance.ensureSemantics();
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'native_ui_kit',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF3F51B5)),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF3F51B5),
        brightness: Brightness.dark,
      ),
      home: const DemoPage(),
    );
  }
}
