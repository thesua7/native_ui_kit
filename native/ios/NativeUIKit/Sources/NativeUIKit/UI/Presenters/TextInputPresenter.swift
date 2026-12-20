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
        alert.addAction(UIAlertAction(title: request.cancelTitle ?? Strings.cancel, style: .cancel) { [weak alert] _ in
            finish(alert) { completion(nil) }
        })
        let confirm = UIAlertAction(title: request.confirmTitle ?? Strings.ok, style: .default) { [weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            finish(alert) { completion(text) }
        }
        alert.addAction(confirm)
        alert.preferredAction = confirm
        return alert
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
