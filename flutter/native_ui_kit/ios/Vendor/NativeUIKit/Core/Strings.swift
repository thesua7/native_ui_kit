import Foundation

/// Localized default button titles. Host apps can override per call.
enum Strings {
    static var ok: String { localized("nativeui.ok") }
    static var cancel: String { localized("nativeui.cancel") }
    static var done: String { localized("nativeui.done") }
    static var start: String { localized("nativeui.start") }
    static var end: String { localized("nativeui.end") }
    static var loading: String { localized("nativeui.loading") }
    static var invalid: String { localized("nativeui.invalid") }
    static var discardChanges: String { localized("nativeui.discardChanges") }
    static var keepEditing: String { localized("nativeui.keepEditing") }

    private static func localized(_ key: String) -> String {
        NSLocalizedString(key, bundle: resourceBundle, comment: "")
    }

    private final class Token {}

    static var resourceBundle: Bundle {
        #if SWIFT_PACKAGE
        return Bundle.module
        #else
        // CocoaPods: the resource bundle the podspecs declare, next to the compiled code.
        let host = Bundle(for: Token.self)
        return ["NativeUIKit_NativeUIKit", "NativeUIKit"].lazy
            .compactMap { host.url(forResource: $0, withExtension: "bundle") }
            .compactMap(Bundle.init(url:))
            .first ?? host
        #endif
    }
}
