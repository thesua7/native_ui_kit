#if canImport(UIKit)
import UIKit

/// Entry point for native UI. Create one per window / engine; instances share no state.
///
/// ```swift
/// let ui = NativeUI()
/// let choice = try await ui.alert(AlertRequest(title: "Delete?", actions: [
///     DialogAction(title: "Cancel", style: .cancel),
///     DialogAction(title: "Delete", style: .destructive),
/// ]))
/// ```
@MainActor
public final class NativeUI {
    /// Default theme for every call; per-call themes are merged on top.
    public var theme: NativeUITheme
    /// What happens when a modal is requested while another is visible.
    public var policy: PresentationPolicy

    let presenters: Presenters
    private let context: PresentationContext
    private let queue = ModalQueue()
    let toaster = Toaster()
    let hud = LoadingHUD()
    private let appState: () -> UIApplication.State

    /// Creates an instance.
    /// - Parameters:
    ///   - context: Where to present. Defaults to the active scene's key window.
    ///   - theme: Default theme; the default inherits the host app.
    ///   - policy: Modal policy; defaults to `.queue`.
    ///   - presenters: Component presenters; replace them to customize.
    public convenience init(
        context: PresentationContext = ActiveScenePresentationContext(),
        theme: NativeUITheme = NativeUITheme(),
        policy: PresentationPolicy = .queue,
        presenters: Presenters = Presenters()
    ) {
        self.init(context: context, theme: theme, policy: policy, presenters: presenters) {
            UIApplication.shared.applicationState
        }
    }

    init(
        context: PresentationContext,
        theme: NativeUITheme,
        policy: PresentationPolicy,
        presenters: Presenters,
        appState: @escaping () -> UIApplication.State
    ) {
        self.context = context
        self.theme = theme
        self.policy = policy
        self.presenters = presenters
        self.appState = appState
    }

    /// Closes visible UI (modals, toast, progress) and drops queued requests; pending modals complete with `nil`.
    public func cancelAll() {
        queue.cancelAll()
        toaster.dismiss()
        hud.hide()
        hud.setSuspended(false)
    }

    /// Whether a modal is visible or waiting.
    var isModalBusy: Bool { queue.isBusy }

    /// The HUD steps aside while a modal is up, and comes back when the queue is idle.
    private func syncHUD() {
        hud.setSuspended(queue.isBusy)
    }

    /// Runs `show` through the modal queue with validation, background check and an exactly-once completion.
    @discardableResult
    func presentModal<Value>(
        theme override: NativeUITheme?,
        validate: () throws -> Void,
        completion: @escaping (Result<Value?, NativeUIError>) -> Void,
        show: @escaping (UIViewController, NativeUITheme, @escaping (Value?) -> Void) -> Dismissible
    ) -> Cancellable {
        let done = OnceCallback(completion)
        let resolved = theme.merged(with: override)
        do {
            try validate()
            let ticket = try queue.submit(policy: policy, start: { [weak self] finish in
                guard let self else {
                    done(.success(nil))
                    return nil
                }
                let handle = DeferredDismissible()
                self.whenHostReady(attemptsLeft: Self.readyAttempts) { result in
                    guard !handle.isCancelled else { return }
                    switch result {
                    case .failure(let error):
                        done(.failure(error))
                        finish()
                        self.syncHUD()
                    case .success(let host):
                        self.hud.setSuspended(true)
                        let shown = show(host, resolved) { [weak self] value in
                            done(.success(value))
                            DispatchQueue.main.async {
                                finish()
                                self?.syncHUD()
                            }
                        }
                        handle.inner = shown
                        // Watchdog: the UI went away without a result (host dismissed by the app,
                        // presentation refused by UIKit) → complete with nil and free the queue.
                        (shown as? ReleaseObservable)?.onRelease { [weak self] in
                            done(.success(nil))
                            finish()
                            self?.syncHUD()
                        }
                    }
                }
                return handle
            }, cancel: { done(.success(nil)) })
            return BlockCancellable { [weak self] in
                ticket.cancel()
                self?.syncHUD()
            }
        } catch {
            done(.failure(error as? NativeUIError ?? NativeUIError(.unsupported, "\(error)")))
            return BlockCancellable.none
        }
    }

    /// The window to show overlays in, after the background check.
    func hostWindow() -> Result<UIWindow, NativeUIError> {
        guard appState() != .background else {
            return .failure(NativeUIError(.appInBackground, "The app is in the background."))
        }
        guard let window = context.window else {
            return .failure(NativeUIError(.noPresenter, "No visible window to present in."))
        }
        return .success(window)
    }

    /// Waits until the top view controller is not mid-transition, so a presentation is never
    /// silently dropped by UIKit while a previous modal is still animating away.
    private func whenHostReady(
        attemptsLeft: Int,
        _ body: @escaping (Result<UIViewController, NativeUIError>) -> Void
    ) {
        let resolved = hostWindow().flatMap { window -> Result<UIViewController, NativeUIError> in
            guard let top = window.topViewController else {
                return .failure(NativeUIError(.noPresenter, "The window has no root view controller."))
            }
            return .success(top)
        }
        guard case .success(let top) = resolved, top.isTransitioning, attemptsLeft > 0 else {
            body(resolved.map { $0.isBeingDismissed ? ($0.presentingViewController ?? $0) : $0 })
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.readyInterval) { [weak self] in
            self?.whenHostReady(attemptsLeft: attemptsLeft - 1, body)
        }
    }

    private static let readyAttempts = 60
    private static let readyInterval = 0.05
}

/// A handle for a modal that is shown later; dismissing it first cancels the presentation.
@MainActor
final class DeferredDismissible: Dismissible {
    var inner: Dismissible?
    private(set) var isCancelled = false

    func dismiss() {
        isCancelled = true
        inner?.dismiss()
    }
}

extension UIViewController {
    var isTransitioning: Bool {
        isBeingPresented || isBeingDismissed || transitionCoordinator != nil
    }
}
#endif
