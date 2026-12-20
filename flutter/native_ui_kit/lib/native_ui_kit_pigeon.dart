import 'package:flutter/foundation.dart';

import 'native_ui_kit_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [NativeUiKitPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonNativeUiKit extends NativeUiKitPlatform {
  /// Creates a new plugin implementation instance.
  PigeonNativeUiKit({@visibleForTesting NativeUiKitPluginApi? api})
    : _hostApi = api ?? NativeUiKitPluginApi();

  final NativeUiKitPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
