import 'dart:async';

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
  _ThemeMode _themeMode = _ThemeMode.inherit;
  PresentationPolicy _policy = PresentationPolicy.queue;

  Future<void> _applyConfig() {
    final theme = switch (_themeMode) {
      _ThemeMode.inherit => const NativeUITheme(),
      _ThemeMode.flutter => NativeUITheme.fromFlutter(Theme.of(context)),
      _ThemeMode.brandDark => const NativeUITheme(
        tintColor: Color(0xFFE65100),
        appearance: NativeUIAppearance.dark,
      ),
    };
    return NativeUI.configure(theme, policy: _policy);
  }

  void _cycleTheme() {
    setState(
      () => _themeMode =
          _ThemeMode.values[(_themeMode.index + 1) % _ThemeMode.values.length],
    );
    unawaited(_applyConfig());
  }

  void _cyclePolicy() {
    const values = PresentationPolicy.values;
    setState(() => _policy = values[(_policy.index + 1) % values.length]);
    unawaited(_applyConfig());
  }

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
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              TextButton(
                key: const ValueKey('theme-toggle'),
                onPressed: _cycleTheme,
                child: Text('Theme: ${_themeMode.name}'),
              ),
              TextButton(
                key: const ValueKey('policy-toggle'),
                onPressed: _cyclePolicy,
                child: Text('Policy: ${_policy.name}'),
              ),
            ],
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

/// Theme setups the demo cycles through: inherit the host app (zero setup),
/// copy the Flutter theme, or force an orange tint in dark mode.
enum _ThemeMode { inherit, flutter, brandDark }
