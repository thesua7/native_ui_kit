import Flutter
import NativeUIKit

/// Type mapping between Pigeon messages and the native core. No UI logic lives here.
enum Mapping {
    static func theme(_ message: ThemeMessage?) -> NativeUITheme? {
        guard let message else { return nil }
        return NativeUITheme(
            tintColor: message.tintArgb.map { RGBAColor(argb: UInt32(truncatingIfNeeded: $0)) },
            appearance: appearance(message.appearance)
        )
    }

    static func policy(_ message: PolicyMessage) -> PresentationPolicy {
        switch message {
        case .queue: return .queue
        case .replace: return .replace
        case .reject: return .reject
        }
    }

    static func alert(_ message: AlertMessage) -> AlertRequest {
        AlertRequest(title: message.title, message: message.message, actions: message.actions.map(action))
    }

    static func flutterError(_ error: Error) -> PigeonError {
        let nativeError = error as? NativeUIError ?? NativeUIError(.unsupported, "\(error)")
        return PigeonError(code: nativeError.code.rawValue, message: nativeError.message, details: nil)
    }

    private static func action(_ message: DialogActionMessage) -> DialogAction {
        let style: ActionStyle
        switch message.style {
        case .normal: style = .default
        case .cancel: style = .cancel
        case .destructive: style = .destructive
        }
        return DialogAction(title: message.title, style: style)
    }

    private static func appearance(_ message: AppearanceMessage) -> Appearance {
        switch message {
        case .system: return .system
        case .light: return .light
        case .dark: return .dark
        }
    }
}
