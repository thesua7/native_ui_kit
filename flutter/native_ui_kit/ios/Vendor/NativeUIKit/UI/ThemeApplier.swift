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

/// A handle that reports when its UI is gone for good, even if no result callback ran
/// (for example when the host was dismissed by the app, or UIKit refused the presentation).
@MainActor
protocol ReleaseObservable {
    /// Runs `body` on the main queue once the UI was released.
    func onRelease(_ body: @escaping @MainActor () -> Void)
}

/// A presented controller that can be closed by the library.
@MainActor
final class PresentedController: Dismissible, ReleaseObservable {
    private weak var controller: UIViewController?

    init(_ controller: UIViewController) {
        self.controller = controller
    }

    func onRelease(_ body: @escaping @MainActor () -> Void) {
        guard let controller else {
            DispatchQueue.main.async(execute: body)
            return
        }
        ReleaseSentinel.attach(to: controller, body)
    }

    func dismiss() {
        guard let controller, controller.presentingViewController != nil else { return }
        controller.dismiss(animated: true)
    }
}

/// Lives as an associated object of a controller and runs its body when the controller is freed.
final class ReleaseSentinel: @unchecked Sendable {
    private let body: @MainActor () -> Void
    nonisolated(unsafe) private static var key: UInt8 = 0

    private init(_ body: @escaping @MainActor () -> Void) {
        self.body = body
    }

    @MainActor
    static func attach(to object: AnyObject, _ body: @escaping @MainActor () -> Void) {
        objc_setAssociatedObject(object, &key, ReleaseSentinel(body), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    deinit {
        let body = self.body
        // Async, so a result delivered during the dismissal always wins over the release.
        DispatchQueue.main.async { MainActor.assumeIsolated { body() } }
    }
}
#endif
