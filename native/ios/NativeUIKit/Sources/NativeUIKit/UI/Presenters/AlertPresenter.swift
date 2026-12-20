#if canImport(UIKit)
import UIKit

/// Presents an ``AlertRequest``.
@MainActor
public protocol AlertPresenting {
    /// Shows the alert from `host` and calls `completion` with the chosen index or `nil`.
    func present(
        _ request: AlertRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible
}

/// Shows alerts with `UIAlertController(.alert)`.
public final class AlertPresenter: AlertPresenting {
    /// Creates the presenter.
    public init() {}

    public func present(
        _ request: AlertRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible {
        let alert = makeController(request, completion: completion)
        ThemeApplier.apply(theme, to: alert, host: host)
        host.present(alert, animated: true)
        return PresentedController(alert)
    }

    func makeController(_ request: AlertRequest, completion: @escaping (Int?) -> Void) -> UIAlertController {
        let alert = UIAlertController(title: request.title, message: request.message, preferredStyle: .alert)
        let actions = request.actions.isEmpty ? [DialogAction(title: Strings.ok)] : request.actions
        for (index, action) in actions.enumerated() {
            let isCancel = action.style == .cancel
            alert.addAction(UIAlertAction(title: action.title, style: action.style.alertStyle) { [weak alert] _ in
                finish(alert) { completion(isCancel ? nil : index) }
            })
        }
        return alert
    }
}

extension ActionStyle {
    var alertStyle: UIAlertAction.Style {
        switch self {
        case .default: return .default
        case .cancel: return .cancel
        case .destructive: return .destructive
        }
    }
}
#endif
