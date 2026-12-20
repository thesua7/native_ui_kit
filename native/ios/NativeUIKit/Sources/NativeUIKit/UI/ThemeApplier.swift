#if canImport(UIKit)
import UIKit

extension RGBAColor {
    /// The UIKit color for this value.
    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: alpha) }
}

extension Appearance {
    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
enum ThemeApplier {
    /// Applies `theme` to a controller about to be presented from `host`, without touching the host.
    static func apply(_ theme: NativeUITheme, to controller: UIViewController, host: UIViewController) {
        controller.view.tintColor = theme.tintColor?.uiColor ?? host.view.window?.tintColor
        controller.overrideUserInterfaceStyle = theme.appearance == .system
            ? host.traitCollection.userInterfaceStyle
            : theme.appearance.interfaceStyle
    }

    /// Applies `theme` to a standalone window (banners, HUD).
    static func apply(_ theme: NativeUITheme, to window: UIWindow, host: UIWindow?) {
        window.tintColor = theme.tintColor?.uiColor ?? host?.tintColor
        window.overrideUserInterfaceStyle = theme.appearance == .system
            ? host?.traitCollection.userInterfaceStyle ?? .unspecified
            : theme.appearance.interfaceStyle
    }
}

/// A presented controller that can be closed by the library.
@MainActor
final class PresentedController: Dismissible {
    private weak var controller: UIViewController?

    init(_ controller: UIViewController) {
        self.controller = controller
    }

    func dismiss() {
        guard let controller, controller.presentingViewController != nil else { return }
        controller.dismiss(animated: true)
    }
}

extension UIViewController {
    /// Presents `controller`, waiting for any running transition to finish first.
    func presentWhenReady(_ controller: UIViewController) {
        guard let coordinator = transitionCoordinator else {
            present(controller, animated: true)
            return
        }
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.present(controller, animated: true)
        }
    }
}
#endif
