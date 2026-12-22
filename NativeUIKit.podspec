Pod::Spec.new do |s|
  s.name             = 'NativeUIKit'
  s.version          = '0.2.0'
  s.summary          = 'Truly native alerts, sheets, pickers, toasts and haptics for UIKit and SwiftUI apps.'
  s.description      = 'The standalone iOS core of native_ui_kit: system UIAlertController, action sheets, ' \
                       'menus, UIDatePicker sheets, share, toasts, loading HUD, haptics and review prompts ' \
                       'behind one async API, with one-modal-at-a-time queueing and theming.'
  s.homepage         = 'https://github.com/thesua7/native_ui_kit'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'thesua7' => 'https://github.com/thesua7' }
  s.source           = { :git => 'https://github.com/thesua7/native_ui_kit.git', :tag => s.version.to_s }
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.9'
  s.source_files     = 'native/ios/NativeUIKit/Sources/NativeUIKit/**/*.swift'
  s.resource_bundles = { 'NativeUIKit_NativeUIKit' => ['native/ios/NativeUIKit/Sources/NativeUIKit/Resources/**/*'] }
end
