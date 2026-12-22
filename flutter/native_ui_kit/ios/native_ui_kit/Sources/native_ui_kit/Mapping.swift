import Flutter
#if canImport(NativeUIKit)
import NativeUIKit // Swift Package Manager; CocoaPods compiles the core into this module.
#endif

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

    static func actionSheet(_ message: ActionSheetMessage) -> ActionSheetRequest {
        ActionSheetRequest(
            title: message.title,
            message: message.message,
            items: message.items.map(item),
            cancelTitle: message.cancelTitle,
            anchor: message.anchor.map(rect)
        )
    }

    /// In `ContentTypeMessage` order.
    private static let contentTypes: [TextContentType] = [
        .username, .password, .newPassword, .oneTimeCode, .email, .phone,
        .name, .givenName, .familyName, .url, .postalCode,
    ]

    static func contentType(_ message: ContentTypeMessage) -> TextContentType {
        contentTypes[message.rawValue]
    }

    static func textInput(_ message: TextInputMessage) -> TextInputRequest {
        TextInputRequest(
            title: message.title,
            message: message.message,
            placeholder: message.placeholder,
            initialText: message.initialText,
            keyboard: keyboard(message.keyboard),
            isSecure: message.secure,
            maxLength: message.maxLength.map { Int($0) },
            confirmTitle: message.confirmTitle,
            cancelTitle: message.cancelTitle,
            rules: TextInputRules(
                required: message.required,
                requiredError: message.requiredError,
                minLength: message.minLength.map { Int($0) },
                minLengthError: message.minLengthError,
                pattern: message.pattern,
                patternError: message.patternError
            ),
            label: message.label,
            contentType: message.contentType.map(contentType)
        )
    }

    static func contextMenu(_ message: ContextMenuMessage) -> ContextMenuRequest {
        ContextMenuRequest(items: message.items.map(item), anchor: rect(message.anchor))
    }

    private static func item(_ message: MenuItemMessage) -> MenuItem {
        MenuItem(title: message.title, icon: message.iosIcon, isDestructive: message.destructive)
    }

    static func rect(_ message: RectMessage) -> AnchorRect {
        AnchorRect(x: message.x, y: message.y, width: message.width, height: message.height)
    }

    private static func keyboard(_ message: KeyboardMessage) -> KeyboardType {
        switch message {
        case .text: return .text
        case .email: return .email
        case .number: return .number
        case .decimal: return .decimal
        case .phone: return .phone
        case .url: return .url
        }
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
