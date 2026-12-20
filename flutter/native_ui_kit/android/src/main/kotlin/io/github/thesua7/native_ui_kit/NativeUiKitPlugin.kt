package io.github.thesua7.native_ui_kit

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** NativeUiKitPlugin */
class NativeUiKitPlugin :
    FlutterPlugin,
    NativeUiKitPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        NativeUiKitPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeUiKitPluginApi.setUp(binding.binaryMessenger, null)
    }
}
