import Foundation

/// Content for the system share sheet. Completes with the chosen activity type, or `nil` when dismissed.
public struct ShareRequest: Sendable {
    public var text: String?
    public var url: String?
    /// Absolute paths of files to share.
    public var files: [String]
    /// MIME type of the files (unused on iOS, which detects types itself).
    public var mimeType: String?
    public var subject: String?
    /// Where the share was started from; the iPad popover points at it.
    public var anchor: AnchorRect?

    public init(
        text: String? = nil, url: String? = nil, files: [String] = [], mimeType: String? = nil,
        subject: String? = nil, anchor: AnchorRect? = nil
    ) {
        self.text = text
        self.url = url
        self.files = files
        self.mimeType = mimeType
        self.subject = subject
        self.anchor = anchor
    }

    /// Throws ``NativeUIError`` with `invalidArgument` if the request cannot be shown.
    public func validate() throws {
        if text.isBlank, url.isBlank, files.isEmpty {
            throw NativeUIError.invalid("Share needs text, a URL or at least one file.")
        }
        var isDirectory: ObjCBool = false
        let allFiles = files.allSatisfy {
            FileManager.default.fileExists(atPath: $0, isDirectory: &isDirectory) && !isDirectory.boolValue
        }
        if !allFiles { throw NativeUIError.invalid("Every file must exist and be a regular file.") }
        if let url, !url.isBlank, URL(string: url)?.scheme?.isEmpty != false {
            throw NativeUIError.invalid("url must be an absolute URL, e.g. https://example.com.")
        }
    }
}

/// Visual style of a toast.
public enum ToastStyle: Sendable {
    case info, success, error
}

/// A short message at the edge of the screen. Completes with `true` if its action was tapped.
public struct ToastRequest: Sendable {
    public var message: String
    public var style: ToastStyle
    public var isLong: Bool
    public var actionTitle: String?
    /// Which edge it shows at; `nil` is the platform default (iOS top, Android bottom).
    public var position: ToastPosition?
    /// Extra distance in points from that edge, e.g. to clear a tab bar or a floating button.
    public var offset: Double
    /// Waits for the visible toast to close instead of replacing it.
    public var queues: Bool

    public init(
        message: String, style: ToastStyle = .info, isLong: Bool = false, actionTitle: String? = nil,
        position: ToastPosition? = nil, offset: Double = 0, queues: Bool = false
    ) {
        self.message = message
        self.style = style
        self.isLong = isLong
        self.actionTitle = actionTitle
        self.position = position
        self.offset = offset
        self.queues = queues
    }

    /// Seconds on screen: 4 short, 10 long or with an action. With VoiceOver on, a toast with an
    /// action stays until it is used or dismissed (``isPersistent(voiceOver:)``).
    public var duration: Double { actionTitle != nil || isLong ? 10 : 4 }

    /// Whether the toast waits for the user instead of timing out.
    public func isPersistent(voiceOver: Bool) -> Bool { voiceOver && actionTitle != nil }

    public func validate() throws {
        if message.isBlank { throw NativeUIError.invalid("A toast needs a message.") }
        if let actionTitle, actionTitle.isBlank { throw NativeUIError.invalid("actionTitle must not be empty.") }
        if offset < 0 || !offset.isFinite { throw NativeUIError.invalid("offset must be zero or positive.") }
    }
}

/// How the loading HUD behaves.
public struct LoadingOptions: Sendable, Equatable {
    /// Hides the HUD on its own after this many seconds; `nil` waits for `hideLoading()`.
    public var timeout: TimeInterval?
    /// Shows a Cancel button (and the VoiceOver escape gesture) that closes the HUD.
    public var isCancellable: Bool

    /// 30 s: long enough for slow networks, short enough that a missed hide never locks the app.
    public static let defaultTimeout: TimeInterval = 30

    public init(timeout: TimeInterval? = LoadingOptions.defaultTimeout, isCancellable: Bool = false) {
        self.timeout = timeout
        self.isCancellable = isCancellable
    }

    public func validate() throws {
        if let timeout, !(timeout > 0) { throw NativeUIError.invalid("timeout must be positive.") }
    }
}

/// Why the HUD closed without `hideLoading()`.
public enum LoadingEnd: Sendable {
    case timedOut, cancelled
}

/// The edge a toast shows at.
public enum ToastPosition: Sendable {
    case top, bottom
}

public enum Haptic: Sendable {
    case light, medium, heavy, selection, success, warning, error
}
