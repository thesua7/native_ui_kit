#if canImport(UIKit)
import UIKit

/// Presents a ``TextInputRequest``.
@MainActor
public protocol TextInputPresenting {
    /// Shows the dialog from `host` and calls `completion` with the text or `nil`.
    func present(
        _ request: TextInputRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (String?) -> Void
    ) -> Dismissible
}

/// Shows text input with `UIAlertController` and one `UITextField`.
public final class TextInputPresenter: TextInputPresenting {
    /// Creates the presenter.
    public init() {}

    public func present(
        _ request: TextInputRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (String?) -> Void
    ) -> Dismissible {
        let alert = makeController(request, completion: completion)
        ThemeApplier.apply(theme, to: alert, host: host)
        host.present(alert, animated: true)
        return PresentedController(alert)
    }

    func makeController(_ request: TextInputRequest, completion: @escaping (String?) -> Void) -> UIAlertController {
        let status = InputStatus(request: request)
        let alert = UIAlertController(title: request.title, message: status.message(), preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = request.placeholder ?? request.label
            field.text = request.initialText
            field.isSecureTextEntry = request.isSecure
            field.keyboardType = request.keyboard.uiKeyboardType
            field.adjustsFontForContentSizeCategory = true
            Self.apply(request.contentType ?? (request.isSecure ? .password : nil), keyboard: request.keyboard, to: field)
        }
        let validation = ValidationLink()
        alert.addAction(UIAlertAction(title: request.cancelTitle ?? Strings.cancel, style: .cancel) { [weak alert] _ in
            validation.detach()
            finish(alert) { completion(nil) }
        })
        let confirm = UIAlertAction(title: request.confirmTitle ?? Strings.ok, style: .default) { [weak alert] _ in
            let text = TextFormat.normalize(alert?.textFields?.first?.text ?? "", keyboard: request.keyboard)
            validation.detach()
            // Defence in depth: the button is disabled while invalid, so this should never fail.
            let accepted = validation.validator.map { $0.check(text) == .valid } ?? true
            finish(alert) { completion(accepted ? text : nil) }
        }
        alert.addAction(confirm)
        alert.preferredAction = confirm
        if let field = alert.textFields?.first {
            let validator = request.rules.isEmpty ? nil : try? TextInputValidator(request.rules, maxLength: request.maxLength)
            validation.attach(validator, status: status, field: field, alert: alert, confirm: confirm)
        }
        return alert
    }

    /// Sets AutoFill, autocorrection and capitalisation for what the field holds.
    static func apply(_ type: TextContentType?, keyboard: KeyboardType, to field: UITextField) {
        field.textContentType = type?.uiTextContentType
        let literal: Bool = switch type {
        case .username, .password, .newPassword, .oneTimeCode, .email, .url, .postalCode: true
        case .phone, .name, .givenName, .familyName, nil: false
        }
        let literalKeyboard = keyboard == .email || keyboard == .url
        if literal || literalKeyboard {
            field.autocorrectionType = .no
            field.spellCheckingType = .no
        }
        field.autocapitalizationType = switch type {
        case .name, .givenName, .familyName: .words
        case .postalCode: .allCharacters
        case nil: keyboard == .text ? .sentences : .none
        default: .none
        }
    }
}

/// The reserved line under the alert message: the error, else a counter near the limit, else
/// blank. Reserving it keeps the alert from jumping in size when an error appears.
@MainActor
final class InputStatus {
    let base: String?
    let maxLength: Int?
    let reservesLine: Bool
    let keyboard: KeyboardType

    init(request: TextInputRequest) {
        keyboard = request.keyboard
        base = request.message
        maxLength = request.maxLength
        reservesLine = !request.rules.isEmpty || request.maxLength != nil
    }

    /// The alert message for `error` and the current `count`.
    func message(error: String? = nil, count: Int = 0) -> String? {
        guard reservesLine else { return base }
        let line: String
        if let error {
            line = error
        } else if let maxLength, count * 5 >= maxLength * 4 {
            line = "\(count)/\(maxLength)"
        } else {
            line = "\u{00A0}"
        }
        guard let base, !base.isEmpty else { return line }
        return base + "\n" + line
    }
}

/// Keeps the text field's actions, so they can be removed when the dialog closes.
@MainActor
final class ValidationLink {
    private(set) var validator: TextInputValidator?
    private var action: UIAction?
    private weak var field: UITextField?
    private var showLater: DispatchWorkItem?
    private var armed = false

    /// A typing pause this long shows the first error.
    static let pause: TimeInterval = 0.8

    /// On every committed change: filters what the keyboard type does not allow, enforces
    /// `maxLength` in user-perceived characters (never while an IME is composing), enables
    /// `confirm` only while valid, and shows the first error late (after a typing pause), then
    /// live. iOS alerts close on any button tap, so OK stays disabled while invalid.
    func attach(
        _ validator: TextInputValidator?,
        status: InputStatus,
        field: UITextField,
        alert: UIAlertController,
        confirm: UIAlertAction
    ) {
        self.validator = validator
        self.field = field
        let keyboard = status.keyboard
        let initial = TextFormat.normalize(field.text ?? "", keyboard: keyboard)
        confirm.isEnabled = validator.map { $0.check(initial) == .valid } ?? true
        alert.message = status.message(count: (field.text ?? "").count)
        let action = UIAction { [weak self, weak alert, weak confirm, weak field] _ in
            guard let self, let field, field.markedTextRange == nil else { return }
            Self.enforce(field, keyboard: keyboard, maxLength: status.maxLength)
            let text = field.text ?? ""
            let outcome = validator?.check(TextFormat.normalize(text, keyboard: keyboard)) ?? .valid
            confirm?.isEnabled = outcome == .valid
            self.showLater?.cancel()
            guard case .invalid(let error) = outcome else {
                alert?.message = status.message(count: text.count)
                return
            }
            let shown = error ?? Strings.invalid
            if self.armed {
                self.show(shown, count: text.count, status: status, alert: alert)
                return
            }
            alert?.message = status.message(count: text.count)
            let later = DispatchWorkItem { [weak self, weak alert] in
                self?.show(shown, count: text.count, status: status, alert: alert)
            }
            self.showLater = later
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.pause, execute: later)
        }
        field.addAction(action, for: .editingChanged)
        self.action = action
    }

    private func show(_ error: String, count: Int, status: InputStatus, alert: UIAlertController?) {
        armed = true
        let message = status.message(error: error, count: count)
        guard alert?.message != message else { return }
        alert?.message = message
        UIAccessibility.post(notification: .announcement, argument: error)
    }

    /// Filters and truncates the field's text, keeping the caret where the user was typing.
    static func enforce(_ field: UITextField, keyboard: KeyboardType, maxLength: Int?) {
        let original = field.text ?? ""
        var text = TextFormat.filter(original, keyboard: keyboard)
        if let maxLength, text.count > maxLength { text = String(text.prefix(maxLength)) }
        guard text != original else { return }
        let caret = field.selectedTextRange.map { field.offset(from: field.beginningOfDocument, to: $0.end) } ?? 0
        let removed = original.utf16.count - text.utf16.count
        field.text = text
        let target = max(0, min(caret - removed, text.utf16.count))
        if let position = field.position(from: field.beginningOfDocument, offset: target) {
            field.selectedTextRange = field.textRange(from: position, to: position)
        }
    }

    /// Removes the text-change action.
    func detach() {
        showLater?.cancel()
        if let action { field?.removeAction(action, for: .editingChanged) }
        action = nil
    }
}

extension TextContentType {
    var uiTextContentType: UITextContentType {
        switch self {
        case .username: return .username
        case .password: return .password
        case .newPassword: return .newPassword
        case .oneTimeCode: return .oneTimeCode
        case .email: return .emailAddress
        case .phone: return .telephoneNumber
        case .name: return .name
        case .givenName: return .givenName
        case .familyName: return .familyName
        case .url: return .URL
        case .postalCode: return .postalCode
        }
    }
}

extension KeyboardType {
    var uiKeyboardType: UIKeyboardType {
        switch self {
        case .text: return .default
        case .email: return .emailAddress
        case .number: return .numberPad
        case .decimal: return .decimalPad
        case .phone: return .phonePad
        case .url: return .URL
        }
    }
}
#endif
