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

extension UIViewController {
    /// Runs `body` once this controller is off screen, dismissing it first if a system action
    /// handler fired while it was still presented (seen with iOS 26+ popover action sheets).
    func afterDismissal(_ body: @escaping () -> Void) {
        guard presentingViewController != nil, !isBeingDismissed else {
            body()
            return
        }
        dismiss(animated: true, completion: body)
    }
}

/// Runs `body` after `controller` (if any) is off screen.
@MainActor
func finish(_ controller: UIViewController?, _ body: @escaping () -> Void) {
    guard let controller else { return body() }
    controller.afterDismissal(body)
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

#endif
