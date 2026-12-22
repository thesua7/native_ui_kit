import Foundation

enum Validation {
    static func menuItems(_ items: [MenuItem]) throws {
        if items.isEmpty { throw NativeUIError.invalid("At least one item is required.") }
        if items.contains(where: { $0.title.isBlank }) {
            throw NativeUIError.invalid("Item titles must not be empty.")
        }
    }

    static func actions(_ actions: [DialogAction]) throws {
        if actions.contains(where: { $0.title.isBlank }) {
            throw NativeUIError.invalid("Action titles must not be empty.")
        }
        if actions.filter({ $0.style == .cancel }).count > 1 {
            throw NativeUIError.invalid("Only one cancel action is allowed.")
        }
    }
}

extension Optional where Wrapped == String {
    var isBlank: Bool { self?.isBlank ?? true }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
