# CocoaPods support for apps that have not moved to Swift Package Manager.
# The NativeUIKit core is compiled into this pod from Vendor/, which tool/vendor_ios_core.sh copies
# from native/ios before publishing (Swift Package Manager uses the core package directly).
Pod::Spec.new do |s|
  s.name             = 'native_ui_kit'
  s.version          = '0.2.0'
  s.summary          = 'Truly native dialogs, sheets, pickers, toasts and haptics for Flutter.'
  s.description      = 'Flutter bridge for the NativeUIKit Swift core.'
  s.homepage         = 'https://github.com/thesua7/native_ui_kit'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'thesua7' => 'https://github.com/thesua7' }
  s.source           = { :path => '.' }
  s.source_files     = ['native_ui_kit/Sources/native_ui_kit/**/*.swift', 'Vendor/NativeUIKit/**/*.swift']
  s.resource_bundles = { 'NativeUIKit_NativeUIKit' => ['Vendor/NativeUIKit/Resources/**/*'] }
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '6.0'
end
