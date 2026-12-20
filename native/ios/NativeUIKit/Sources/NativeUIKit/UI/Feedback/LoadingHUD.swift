#if canImport(UIKit)
import SwiftUI
import UIKit

/// A blocking progress overlay in its own window.
@MainActor
final class LoadingHUD {
    private var window: OverlayWindow?
    private let model = HUDModel()

    var isShowing: Bool { window != nil }

    func show(message: String?, theme: NativeUITheme, over host: UIWindow) -> Bool {
        let text = message ?? Strings.loading
        model.message = text
        if window == nil {
            window = OverlayWindow.make(over: host, level: .alert + 1, theme: theme, root: HUDView(model: model))
            withAnimation(.easeOut(duration: 0.2)) { model.isVisible = true }
        }
        UIAccessibility.post(notification: .announcement, argument: text)
        return window != nil
    }

    func hide() {
        guard let window else { return }
        self.window = nil
        withAnimation(.easeIn(duration: 0.15)) { model.isVisible = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { window.isHidden = true }
    }
}

@MainActor
final class HUDModel: ObservableObject {
    @Published var isVisible = false
    @Published var message = ""
}

struct HUDView: View {
    @ObservedObject var model: HUDModel

    var body: some View {
        ZStack {
            Color.black.opacity(model.isVisible ? 0.2 : 0).ignoresSafeArea()
            if model.isVisible {
                VStack(spacing: 14) {
                    ProgressView().controlSize(.large)
                    Text(model.message).font(.callout.weight(.medium)).multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(minWidth: 140)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.updatesFrequently)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .accessibilityAddTraits(.isModal)
    }
}
#endif
