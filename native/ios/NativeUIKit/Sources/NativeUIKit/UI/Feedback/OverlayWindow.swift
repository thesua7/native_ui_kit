#if canImport(UIKit)
import SwiftUI
import UIKit

/// A window above the app for overlays.
final class OverlayWindow: UIWindow {
    /// When set, only touches inside its rect are handled; all others reach the app below.
    var hitRegion: HitRegion?

    static func make(over host: UIWindow, level: UIWindow.Level, theme: NativeUITheme, root: some View) -> OverlayWindow? {
        guard let scene = host.windowScene else { return nil }
        let window = OverlayWindow(windowScene: scene)
        let controller = UIHostingController(rootView: AnyView(root))
        controller.view.backgroundColor = .clear
        window.rootViewController = controller
        window.windowLevel = level
        window.backgroundColor = .clear
        ThemeApplier.apply(theme, to: window, host: host)
        window.isHidden = false
        return window
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hitRegion else { return super.hitTest(point, with: event) }
        return hitRegion.rect.contains(point) ? super.hitTest(point, with: event) : nil
    }
}

/// The touchable area of a pass-through overlay, in window coordinates.
@MainActor
final class HitRegion {
    var rect: CGRect = .zero
}

/// Reports a view's frame in window coordinates whenever it changes.
struct FrameReporter: View {
    let onFrame: (CGRect) -> Void

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .onAppear { onFrame(proxy.frame(in: .global)) }
                .onChange(of: proxy.frame(in: .global)) { onFrame($0) }
        }
    }
}

/// Drives an overlay's appear / disappear animation.
@MainActor
final class OverlayModel: ObservableObject {
    @Published var isVisible = false
}

extension ToastStyle {
    var symbol: String {
        switch self {
        case .info: "info.circle.fill"
        case .success: "checkmark.circle.fill"
        case .error: "exclamationmark.triangle.fill"
        }
    }

    var color: Color {
        switch self {
        case .info: .accentColor
        case .success: .green
        case .error: .red
        }
    }
}
#endif
