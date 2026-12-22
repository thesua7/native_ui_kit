#if canImport(NativeUIKit)
import NativeUIKit // Swift Package Manager; CocoaPods compiles the core into this module.
#endif

/// Converts share / toast / haptic messages to the native core's models.
enum FeedbackMapping {
    static func share(_ message: ShareMessage) -> ShareRequest {
        ShareRequest(
            text: message.text, url: message.url, files: message.files, mimeType: message.mimeType,
            subject: message.subject, anchor: message.anchor.map(Mapping.rect)
        )
    }

    static func toast(_ message: ToastMessage) -> ToastRequest {
        let style: ToastStyle = switch message.style {
        case .info: .info
        case .success: .success
        case .error: .error
        }
        let position: ToastPosition? = message.position.map { $0 == .top ? .top : .bottom }
        return ToastRequest(message: message.message, style: style, isLong: message.long, actionTitle: message.actionTitle,
                            position: position, offset: message.offset, queues: message.queues)
    }

    static func loading(_ message: LoadingOptionsMessage) -> LoadingOptions {
        LoadingOptions(timeout: message.timeoutMs.map { Double($0) / 1000 }, isCancellable: message.cancellable)
    }

    static func loadingEnd(_ end: LoadingEnd) -> LoadingEndMessage {
        switch end {
        case .timedOut: .timedOut
        case .cancelled: .cancelled
        }
    }

    static func haptic(_ message: HapticMessage) -> Haptic {
        switch message {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .selection: .selection
        case .success: .success
        case .warning: .warning
        case .error: .error
        }
    }
}
