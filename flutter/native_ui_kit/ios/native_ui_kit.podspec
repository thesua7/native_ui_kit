# CocoaPods support for apps that have not moved to Swift Package Manager.
# The plugin is only a thin Pigeon bridge; the UI lives in the NativeUIKit pod.
Pod::Spec.new do |s|
  s.name             = 'native_ui_kit'
  s.version          = '0.1.0'
  s.summary          = 'Truly native dialogs, sheets, pickers, toasts and haptics for Flutter.'
  s.description      = 'Flutter bridge for the NativeUIKit Swift core.'
  s.homepage         = 'https://github.com/thesua7/native_ui_kit'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'thesua7' => 'https://github.com/thesua7' }
  s.source           = { :path => '.' }
  s.source_files     = 'native_ui_kit/Sources/native_ui_kit/**/*.swift'
  s.dependency 'Flutter'
  s.dependency 'NativeUIKit', '~> 0.1.0'
  s.platform         = :ios, '15.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.9'
end
