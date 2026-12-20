#if canImport(UIKit)
import SwiftUI
import UIKit

/// Shows toasts as a SwiftUI banner in its own window at the top. A new toast replaces the visible one.
@MainActor
final class Toaster {
    private var window: OverlayWindow?
    private var model: OverlayModel?
    private var completion: ((Bool) -> Void)?
    private var timer: DispatchWorkItem?

    func show(_ request: ToastRequest, theme: NativeUITheme, over host: UIWindow, completion: @escaping (Bool) -> Void) {
        dismiss(animated: false)
        let model = OverlayModel()
        let region = HitRegion()
        let banner = ToastBanner(request: request, tint: theme.swiftUITint, model: model,
                                 onAction: { [weak self] in self?.finish(tapped: true) },
                                 onSwipe: { [weak self] in self?.finish(tapped: false) },
                                 onFrame: { region.rect = $0 })
        guard let window = OverlayWindow.make(over: host, level: .statusBar + 1, theme: theme, root: banner) else {
            completion(false)
            return
        }
        window.hitRegion = region
        self.window = window
        self.model = model
        self.completion = completion
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { model.isVisible = true }
        UIAccessibility.post(notification: .announcement, argument: request.message)
        let timer = DispatchWorkItem { [weak self] in self?.finish(tapped: false) }
        self.timer = timer
        let voiceOverExtra = UIAccessibility.isVoiceOverRunning ? 4.0 : 0
        DispatchQueue.main.asyncAfter(deadline: .now() + request.duration + voiceOverExtra, execute: timer)
    }

    func dismiss(animated: Bool = true) {
        guard completion != nil else { return }
        finish(tapped: false, animated: animated)
    }

    private func finish(tapped: Bool, animated: Bool = true) {
        timer?.cancel()
        let done = completion
        completion = nil
        let window = self.window
        self.window = nil
        if animated {
            withAnimation(.easeIn(duration: 0.2)) { model?.isVisible = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { window?.isHidden = true }
        } else {
            window?.isHidden = true
        }
        model = nil
        done?(tapped)
    }
}

struct ToastBanner: View {
    let request: ToastRequest
    let tint: Color?
    @ObservedObject var model: OverlayModel
    let onAction: () -> Void
    let onSwipe: () -> Void
    let onFrame: (CGRect) -> Void

    var body: some View {
        VStack {
            if model.isVisible {
                HStack(spacing: 12) {
                    Image(systemName: request.style.symbol)
                        .foregroundColor(request.style == .info ? (tint ?? .accentColor) : request.style.color)
                        .accessibilityHidden(true)
                    Text(request.message)
                        .font(.subheadline.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if let title = request.actionTitle {
                        Button(title, action: onAction)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(tint ?? .accentColor)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: 44)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
                .padding(.horizontal, 16)
                .frame(maxWidth: 560)
                .accessibilityElement(children: .contain)
                .background(FrameReporter(onFrame: onFrame))
                .gesture(DragGesture().onEnded { if $0.translation.height < -20 { onSwipe() } })
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .padding(.top, 8)
    }
}
#endif
