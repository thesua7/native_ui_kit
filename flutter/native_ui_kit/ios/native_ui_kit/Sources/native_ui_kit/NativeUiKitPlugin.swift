import Flutter
import UIKit

public class NativeUiKitPlugin: NSObject, FlutterPlugin, NativeUiKitPluginApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = NativeUiKitPlugin()
    NativeUiKitPluginApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  public func getPlatformVersion() throws -> String {
    return "iOS " + UIDevice.current.systemVersion
  }
}
