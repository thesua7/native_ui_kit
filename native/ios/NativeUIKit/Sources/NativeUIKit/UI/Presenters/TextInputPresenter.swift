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
        let alert = UIAlertController(title: request.title, message: request.message, preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = request.placeholder
            field.text = request.initialText
            field.isSecureTextEntry = request.isSecure
            field.keyboardType = request.keyboard.uiKeyboardType
            field.textContentType = request.isSecure ? .password : nil
            field.autocapitalizationType = request.keyboard == .text ? .sentences : .none
            field.adjustsFontForContentSizeCategory = true
            if let maxLength = request.maxLength {
                field.addAction(UIAction { [weak field] _ in
                    guard let field, let text = field.text, text.count > maxLength else { return }
                    field.text = String(text.prefix(maxLength))
                }, for: .editingChanged)
            }
        }
        let validation = ValidationLink()
        alert.addAction(UIAlertAction(title: request.cancelTitle ?? Strings.cancel, style: .cancel) { [weak alert] _ in
            validation.detach()
            finish(alert) { completion(nil) }
        })
        let confirm = UIAlertAction(title: request.confirmTitle ?? Strings.ok, style: .default) { [weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            validation.detach()
            // Defence in depth: the button is disabled while invalid, so this should never fail.
            let accepted = validation.validator.map { $0.check(text) == .valid } ?? true
            finish(alert) { completion(accepted ? text : nil) }
        }
        alert.addAction(confirm)
        alert.preferredAction = confirm
        if !request.rules.isEmpty, let field = alert.textFields?.first,
           let validator = try? TextInputValidator(request.rules, maxLength: request.maxLength) {
            validation.attach(validator, field: field, alert: alert, confirm: confirm, message: request.message)
        }
        return alert
    }
}

/// Keeps the text field's validation action, so it can be removed when the dialog closes.
@MainActor
final class ValidationLink {
    private(set) var validator: TextInputValidator?
    private var action: UIAction?
    private weak var field: UITextField?

    /// Validates on every change: enables `confirm` only while valid and shows the first error
    /// in the alert's message after the first edit. The regex was compiled once, in `validator`.
    func attach(
        _ validator: TextInputValidator,
        field: UITextField,
        alert: UIAlertController,
        confirm: UIAlertAction,
        message: String?
    ) {
        self.validator = validator
        self.field = field
        confirm.isEnabled = validator.check(field.text ?? "") == .valid
        let action = UIAction { [weak alert, weak confirm, weak field] _ in
            let outcome = validator.check(field?.text ?? "")
            confirm?.isEnabled = outcome == .valid
            if case .invalid(let error?) = outcome {
                alert?.message = error
            } else {
                alert?.message = message
            }
        }
        field.addAction(action, for: .editingChanged)
        self.action = action
    }

    /// Removes the text-change action.
    func detach() {
        if let action { field?.removeAction(action, for: .editingChanged) }
        action = nil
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
