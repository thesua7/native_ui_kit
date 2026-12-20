import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/native_ui_kit_pigeon.dart';
import 'package:native_ui_kit/native_ui_kit_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockNativeUiKitPlatform
    with MockPlatformInterfaceMixin
    implements NativeUiKitPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = NativeUiKitPlatform.instance;

  test('PigeonNativeUiKit is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonNativeUiKit>());
  });

  test('getPlatformVersion', () async {
    NativeUiKit nativeUiKitPlugin = NativeUiKit();
    MockNativeUiKitPlatform fakePlatform = MockNativeUiKitPlatform();
    NativeUiKitPlatform.instance = fakePlatform;

    expect(await nativeUiKitPlugin.getPlatformVersion(), '42');
  });
}
