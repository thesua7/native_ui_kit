
import 'native_ui_kit_platform_interface.dart';

class NativeUiKit {
  Future<String?> getPlatformVersion() {
    return NativeUiKitPlatform.instance.getPlatformVersion();
  }
}
