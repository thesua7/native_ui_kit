import Foundation

/// Role of a dialog button.
public enum ActionStyle: String, Sendable, CaseIterable {
    case `default`
    /// Closes without a choice; the call completes with `nil`.
    case cancel
    /// A destructive choice, shown in red.
    case destructive
}

/// A button in an alert.
public struct DialogAction: Equatable, Sendable {
    public var title: String
    public var style: ActionStyle

    /// Creates a button.
    public init(title: String, style: ActionStyle = .default) {
        self.title = title
        self.style = style
    }
}

/// An alert / confirm dialog. Completes with the index of the tapped non-cancel action, or `nil`.
public struct AlertRequest: Equatable, Sendable {
    public var title: String?
    public var message: String?
    public var actions: [DialogAction]

    /// Creates an alert. With no actions a single "OK" button is shown.
    public init(title: String?, message: String? = nil, actions: [DialogAction] = []) {
        self.title = title
        self.message = message
        self.actions = actions
    }

    /// Checks the request.
    /// - Throws: ``NativeUIError`` `invalid_argument` if title and message are both empty,
    ///   a title is empty, or there is more than one cancel action.
    public func validate() throws {
        if title.isBlank && message.isBlank {
            throw NativeUIError.invalid("An alert needs a title or a message.")
        }
        try Validation.actions(actions)
    }
}
