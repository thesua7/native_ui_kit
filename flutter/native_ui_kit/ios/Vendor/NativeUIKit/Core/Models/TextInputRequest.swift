/// Keyboard layout for text input.
public enum KeyboardType: String, Sendable, CaseIterable {
    case text
    case email
    case number
    case decimal
    case phone
    case url
}

/// A dialog with one text field. Completes with the entered text, or `nil` for cancel.
/// What the field holds, so AutoFill, password managers and the keyboard can help.
public enum TextContentType: String, Sendable, CaseIterable {
    case username
    case password
    case newPassword
    case oneTimeCode
    case email
    case phone
    case name
    case givenName
    case familyName
    case url
    case postalCode
}

public struct TextInputRequest: Equatable, Sendable {
    public var title: String?
    public var message: String?
    public var placeholder: String?
    public var initialText: String?
    public var keyboard: KeyboardType
    /// Hides the typed text (password entry). On Android it also blocks screenshots of the dialog.
    public var isSecure: Bool
    /// Maximum number of characters; `nil` means no limit.
    public var maxLength: Int?
    public var confirmTitle: String?
    public var cancelTitle: String?
    /// Validation rules; the confirm button is disabled while the text fails them.
    public var rules: TextInputRules
    /// A short label for the field. iOS alerts have no label slot: it is the placeholder when
    /// `placeholder` is not set (the alert title acts as the label).
    public var label: String?
    /// What the field holds; defaults to a password for secure fields.
    public var contentType: TextContentType?

    /// Creates a request.
    public init(
        title: String?,
        message: String? = nil,
        placeholder: String? = nil,
        initialText: String? = nil,
        keyboard: KeyboardType = .text,
        isSecure: Bool = false,
        maxLength: Int? = nil,
        confirmTitle: String? = nil,
        cancelTitle: String? = nil,
        rules: TextInputRules = TextInputRules(),
        label: String? = nil,
        contentType: TextContentType? = nil
    ) {
        self.title = title
        self.message = message
        self.placeholder = placeholder
        self.initialText = initialText
        self.keyboard = keyboard
        self.isSecure = isSecure
        self.maxLength = maxLength
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.rules = rules
        self.label = label
        self.contentType = contentType
    }

    /// Checks the request.
    /// - Throws: ``NativeUIError`` `invalid_argument` for a missing title and message,
    ///   a non-positive `maxLength`, initial text longer than `maxLength`, or invalid
    ///   ``rules`` (see ``TextInputValidator/init(_:maxLength:)``).
    public func validate() throws {
        if title.isBlank && message.isBlank {
            throw NativeUIError.invalid("A text input needs a title or a message.")
        }
        if let maxLength {
            if maxLength <= 0 { throw NativeUIError.invalid("maxLength must be positive.") }
            if (initialText?.count ?? 0) > maxLength {
                throw NativeUIError.invalid("initialText is longer than maxLength.")
            }
        }
        if !rules.isEmpty { _ = try TextInputValidator(rules, maxLength: maxLength) }
    }
}
