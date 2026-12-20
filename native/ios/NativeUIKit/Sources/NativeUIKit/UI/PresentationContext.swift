#if canImport(UIKit)
import UIKit

/// Tells NativeUIKit where to present UI. Implement it to bind to a specific window or scene.
@MainActor
public protocol PresentationContext: AnyObject {
    /// The window to present in, or `nil` if none is visible.
    var window: UIWindow? { get }
}

/// Presents in the key window of the foreground-active scene.
@MainActor
public final class ActiveScenePresentationContext: PresentationContext {
    /// Creates the default context.
    public init() {}

    public var window: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let ordered = scenes.filter { $0.activationState == .foregroundActive }
            + scenes.filter { $0.activationState == .foregroundInactive }
        for scene in ordered {
            if let key = scene.windows.first(where: \.isKeyWindow) ?? scene.windows.first { return key }
        }
        return nil
    }
}

/// Presents in the window that currently shows `view` (held weakly).
@MainActor
public final class ViewPresentationContext: PresentationContext {
    private weak var view: UIView?
    private let fallback = ActiveScenePresentationContext()

    /// Creates a context bound to `view`, falling back to the active scene.
    public init(view: UIView?) {
        self.view = view
    }

    public var window: UIWindow? { view?.window ?? fallback.window }
}

extension UIWindow {
    /// The top-most presented view controller that is not being dismissed.
    var topViewController: UIViewController? {
        var top = rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed {
            top = next
        }
        return top
    }
}
#endif
