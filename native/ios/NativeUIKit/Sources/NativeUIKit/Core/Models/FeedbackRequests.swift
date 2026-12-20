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
    /// Show for about 4 s instead of about 2 s (about 6 s while an action is shown).
    public var isLong: Bool
    public var actionTitle: String?

    public init(message: String, style: ToastStyle = .info, isLong: Bool = false, actionTitle: String? = nil) {
        self.message = message
        self.style = style
        self.isLong = isLong
        self.actionTitle = actionTitle
    }

    /// Seconds the toast stays visible.
    public var duration: Double { actionTitle != nil ? 6 : (isLong ? 4 : 2) }

    /// Throws ``NativeUIError`` with `invalidArgument` if the request cannot be shown.
    public func validate() throws {
        if message.isBlank { throw NativeUIError.invalid("A toast needs a message.") }
        if let actionTitle, actionTitle.isBlank { throw NativeUIError.invalid("actionTitle must not be empty.") }
    }
}

/// Kinds of haptic feedback. They follow the user's system haptics setting.
public enum Haptic: Sendable {
    case light, medium, heavy, selection, success, warning, error
}
