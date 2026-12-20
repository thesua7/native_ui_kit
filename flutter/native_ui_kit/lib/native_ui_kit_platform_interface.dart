import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'native_ui_kit_pigeon.dart';

abstract class NativeUiKitPlatform extends PlatformInterface {
  /// Constructs a NativeUiKitPlatform.
  NativeUiKitPlatform() : super(token: _token);

  static final Object _token = Object();

  static NativeUiKitPlatform _instance = PigeonNativeUiKit();

  /// The instance of [NativeUiKitPlatform] to use.
  ///
  /// Defaults to [PigeonNativeUiKit].
  static NativeUiKitPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [NativeUiKitPlatform] when
  /// they register themselves.
  static set instance(NativeUiKitPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
