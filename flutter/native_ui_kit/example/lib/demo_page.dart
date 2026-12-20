import 'package:material_ui/material_ui.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit_example/demos.dart';

class DemoPage extends StatefulWidget {
  const new({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final List<String> _log = [];

  Future<void> _run(Demo demo, BuildContext tileContext) async {
    String entry;
    try {
      entry = '${demo.id} → ${await demo.run(tileContext)}';
    } on NativeUIException catch (error) {
      entry = '${demo.id} → error ${error.code.value}';
    }
    if (mounted) setState(() => _log.insert(0, entry));
  }

  @override
  Widget build(BuildContext context) {
    final last = _log.isEmpty ? 'none' : _log.first;
    final calls = _log.length;
    return Scaffold(
      appBar: AppBar(title: const Text('native_ui_kit')),
      body: Column(
        children: [
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Last result: $last (calls: $calls)',
                key: const ValueKey('last-result'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                for (final demo in demos)
                  Builder(
                    builder: (tileContext) => ListTile(
                      key: ValueKey('demo-${demo.id}'),
                      title: Text(demo.title),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _run(demo, tileContext),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
