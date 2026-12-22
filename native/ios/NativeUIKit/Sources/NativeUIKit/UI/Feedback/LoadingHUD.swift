#if canImport(UIKit)
import SwiftUI
import UIKit

/// A blocking progress overlay in its own window.
///
/// - Touches are blocked at once, but it only appears after a short grace time, so fast work
///   never flashes it; once visible it stays a minimum time.
/// - Calling `show` again updates the text in place.
/// - It hides on its own after the timeout, and optionally offers Cancel.
/// - While a modal is up it steps aside (modals live in the app window, below this one).
@MainActor
final class LoadingHUD {
    static let grace: TimeInterval = 0.3
    static let minimumVisible: TimeInterval = 0.5

    private var window: OverlayWindow?
    private let model = HUDModel()
    private var visibleSince: Date?
    private var suspended = false
    private var onEnd: ((LoadingEnd) -> Void)?
    private var revealWork: DispatchWorkItem?
    private var timeoutWork: DispatchWorkItem?
    private var closeWork: DispatchWorkItem?
    private let clock: () -> Date

    init(clock: @escaping () -> Date = Date.init) {
        self.clock = clock
    }

    var isShowing: Bool { window != nil && closeWork == nil }

    func show(
        message: String?, theme: NativeUITheme, over host: UIWindow,
        options: LoadingOptions = LoadingOptions(), onEnd: ((LoadingEnd) -> Void)? = nil
    ) -> Bool {
        closeWork?.cancel()
        closeWork = nil
        let text = message ?? Strings.loading
        let changed = model.message != text
        model.message = text
        model.isCancellable = options.isCancellable
        model.reduceMotion = UIAccessibility.isReduceMotionEnabled
        model.onCancel = { [weak self] in self?.end(.cancelled) }
        self.onEnd = onEnd
        restartTimeout(options.timeout)
        if window != nil {
            if changed, visibleSince != nil { UIAccessibility.post(notification: .announcement, argument: text) }
            return true
        }
        guard let created = OverlayWindow.make(over: host, level: .alert + 1, theme: theme, root: HUDView(model: model))
        else { return false }
        window = created
        created.isHidden = suspended
        let reveal = DispatchWorkItem { [weak self] in self?.reveal() }
        revealWork = reveal
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.grace, execute: reveal)
        return true
    }

    /// Hides it, after the minimum display time if it is visible.
    func hide() {
        revealWork?.cancel()
        timeoutWork?.cancel()
        onEnd = nil
        guard window != nil, closeWork == nil else { return }
        guard let visibleSince else {
            close(animated: false)
            return
        }
        let remaining = Self.minimumVisible - clock().timeIntervalSince(visibleSince)
        guard remaining > 0 else {
            close(animated: true)
            return
        }
        let work = DispatchWorkItem { [weak self] in self?.close(animated: true) }
        closeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + remaining, execute: work)
    }

    /// Steps aside while a modal is visible, and comes back afterwards.
    func setSuspended(_ value: Bool) {
        guard suspended != value else { return }
        suspended = value
        window?.isHidden = value
    }

    private func reveal() {
        revealWork = nil
        visibleSince = clock()
        withAnimation(model.reduceMotion ? .linear(duration: 0.15) : .easeOut(duration: 0.2)) { model.isVisible = true }
        UIAccessibility.post(notification: .announcement, argument: model.message)
    }

    private func restartTimeout(_ timeout: TimeInterval?) {
        timeoutWork?.cancel()
        guard let timeout else { return }
        let work = DispatchWorkItem { [weak self] in self?.end(.timedOut) }
        timeoutWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout, execute: work)
    }

    private func end(_ reason: LoadingEnd) {
        let onEnd = self.onEnd
        revealWork?.cancel()
        timeoutWork?.cancel()
        self.onEnd = nil
        close(animated: true)
        onEnd?(reason)
    }

    private func close(animated: Bool) {
        closeWork?.cancel()
        closeWork = nil
        revealWork?.cancel()
        guard let window else { return }
        self.window = nil
        visibleSince = nil
        guard animated else {
            model.isVisible = false
            window.isHidden = true
            return
        }
        withAnimation(.easeIn(duration: 0.15)) { model.isVisible = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { window.isHidden = true }
    }
}

@MainActor
final class HUDModel: ObservableObject {
    @Published var isVisible = false
    @Published var message = ""
    @Published var isCancellable = false
    var reduceMotion = false
    var onCancel: () -> Void = {}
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
                    if model.isCancellable {
                        Button(Strings.cancel, action: model.onCancel)
                            .font(.callout.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                }
                .padding(24)
                .frame(minWidth: 140)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .accessibilityElement(children: model.isCancellable ? .contain : .combine)
                .accessibilityAddTraits(.updatesFrequently)
                .transition(model.reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { if model.isCancellable { model.onCancel() } }
    }
}
#endif
