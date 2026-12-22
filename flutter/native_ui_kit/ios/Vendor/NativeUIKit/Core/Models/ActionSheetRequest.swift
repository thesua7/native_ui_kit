/// A choice in an action sheet or menu.
public struct MenuItem: Equatable, Sendable {
    public var title: String
    /// SF Symbol name (iOS) or drawable resource name (Android). Optional.
    public var icon: String?
    public var isDestructive: Bool

    /// Creates an item.
    public init(title: String, icon: String? = nil, isDestructive: Bool = false) {
        self.title = title
        self.icon = icon
        self.isDestructive = isDestructive
    }
}

/// An action sheet. Completes with the chosen item's index, or `nil` for cancel.
/// On iPad it is shown as a popover pointing at `anchor` (or the bottom center if `nil`).
/// `UIAlertController` has no public icon API, so `MenuItem.icon` is not shown in iOS action sheets.
public struct ActionSheetRequest: Equatable, Sendable {
    public var title: String?
    public var message: String?
    public var items: [MenuItem]
    /// Cancel button title; `nil` uses the localized "Cancel".
    public var cancelTitle: String?
    public var anchor: AnchorRect?

    /// Creates a request.
    public init(
        title: String? = nil,
        message: String? = nil,
        items: [MenuItem],
        cancelTitle: String? = nil,
        anchor: AnchorRect? = nil
    ) {
        self.title = title
        self.message = message
        self.items = items
        self.cancelTitle = cancelTitle
        self.anchor = anchor
    }

    /// Checks the request.
    /// - Throws: ``NativeUIError`` `invalid_argument` for no items or an empty item title.
    public func validate() throws {
        try Validation.menuItems(items)
        try anchor?.validate()
    }
}

/// A menu anchored to a rectangle. Completes with the chosen item's index, or `nil` when dismissed.
public struct ContextMenuRequest: Equatable, Sendable {
    public var items: [MenuItem]
    public var anchor: AnchorRect

    /// Creates a request.
    public init(items: [MenuItem], anchor: AnchorRect) {
        self.items = items
        self.anchor = anchor
    }

    /// Checks the request.
    public func validate() throws {
        try Validation.menuItems(items)
        try anchor.validate()
    }
}
