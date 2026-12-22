#if canImport(UIKit)
import SwiftUI
import UIKit

/// Shows toasts as a SwiftUI banner in its own pass-through window, at the top by default.
/// A new toast replaces the visible one unless it asks to queue.
@MainActor
final class Toaster {
    private struct Queued {
        let request: ToastRequest
        let theme: NativeUITheme
        weak var host: UIWindow?
        let completion: (Bool) -> Void
    }

    private var window: OverlayWindow?
    private var model: OverlayModel?
    private var completion: ((Bool) -> Void)?
    private var timer: DispatchWorkItem?
    private var waiting: [Queued] = []

    func show(_ request: ToastRequest, theme: NativeUITheme, over host: UIWindow, completion: @escaping (Bool) -> Void) {
        if request.queues, self.completion != nil {
            waiting.append(Queued(request: request, theme: theme, host: host, completion: completion))
            return
        }
        present(request, theme: theme, over: host, completion: completion)
    }

    /// Closes the visible toast and drops queued ones; all complete with `false`.
    func dismiss(animated: Bool = true) {
        let dropped = waiting
        waiting.removeAll()
        dropped.forEach { $0.completion(false) }
        guard completion != nil else { return }
        finish(tapped: false, animated: animated, showNext: false)
    }

    private func present(
        _ request: ToastRequest, theme: NativeUITheme, over host: UIWindow, completion: @escaping (Bool) -> Void
    ) {
        if self.completion != nil { finish(tapped: false, animated: false, showNext: false) }
        let model = OverlayModel()
        let region = HitRegion()
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        let banner = ToastBanner(request: request, tint: theme.swiftUITint, model: model, reduceMotion: reduceMotion,
                                 onAction: { [weak self] in self?.finish(tapped: true) },
                                 onDismiss: { [weak self] in self?.finish(tapped: false) },
                                 onFrame: { region.rect = $0 })
        guard let window = OverlayWindow.make(over: host, level: .statusBar + 1, theme: theme, root: banner) else {
            completion(false)
            return
        }
        window.hitRegion = region
        self.window = window
        self.model = model
        self.completion = completion
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.85)) {
            model.isVisible = true
        }
        let spoken = request.actionTitle.map { "\(request.message). \($0)" } ?? request.message
        UIAccessibility.post(notification: .announcement, argument: spoken)
        let voiceOver = UIAccessibility.isVoiceOverRunning
        // With VoiceOver a toast with an action waits until it is used or dismissed (escape gesture).
        guard !request.isPersistent(voiceOver: voiceOver) else { return }
        let timer = DispatchWorkItem { [weak self] in self?.finish(tapped: false) }
        self.timer = timer
        DispatchQueue.main.asyncAfter(deadline: .now() + request.duration + (voiceOver ? 4 : 0), execute: timer)
    }

    private func finish(tapped: Bool, animated: Bool = true, showNext: Bool = true) {
        timer?.cancel()
        timer = nil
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
        guard showNext else { return }
        while !waiting.isEmpty {
            let next = waiting.removeFirst()
            guard let host = next.host else {
                next.completion(false)
                continue
            }
            present(next.request, theme: next.theme, over: host, completion: next.completion)
            return
        }
    }
}

struct ToastBanner: View {
    let request: ToastRequest
    let tint: Color?
    @ObservedObject var model: OverlayModel
    let reduceMotion: Bool
    let onAction: () -> Void
    let onDismiss: () -> Void
    let onFrame: (CGRect) -> Void

    private var atBottom: Bool { request.position == .bottom }

    var body: some View {
        VStack {
            if atBottom { Spacer() }
            if model.isVisible {
                banner
                    .transition(reduceMotion ? .opacity : .move(edge: atBottom ? .bottom : .top).combined(with: .opacity))
            }
            if !atBottom { Spacer() }
        }
        .padding(atBottom ? .bottom : .top, 8 + request.offset)
    }

    private var banner: some View {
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
                    .frame(minHeight: 44)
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
        .accessibilityAction(.escape, onDismiss)
        .background(FrameReporter(onFrame: onFrame))
        .gesture(DragGesture().onEnded { value in
            let distance = value.translation.height
            if atBottom ? distance > 20 : distance < -20 { onDismiss() }
        })
    }
}
#endif
