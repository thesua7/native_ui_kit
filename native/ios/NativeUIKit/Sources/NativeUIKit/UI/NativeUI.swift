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

    /// Closes visible UI and drops queued requests; every pending call completes with `nil`.
    public func cancelAll() {
        queue.cancelAll()
    }

    /// Runs `show` through the modal queue with validation, background check and an exactly-once completion.
    func presentModal<Value>(
        theme override: NativeUITheme?,
        validate: () throws -> Void,
        completion: @escaping (Result<Value?, NativeUIError>) -> Void,
        show: @escaping (UIViewController, NativeUITheme, @escaping (Value?) -> Void) -> Dismissible
    ) {
        let done = OnceCallback(completion)
        let resolved = theme.merged(with: override)
        do {
            try validate()
            try queue.submit(policy: policy, start: { [weak self] finish in
                guard let self else {
                    done(.success(nil))
                    return nil
                }
                switch self.host() {
                case .failure(let error):
                    done(.failure(error))
                    return nil
                case .success(let host):
                    return show(host, resolved) { value in
                        done(.success(value))
                        DispatchQueue.main.async { finish() }
                    }
                }
            }, cancel: { done(.success(nil)) })
        } catch {
            done(.failure(error as? NativeUIError ?? NativeUIError(.unsupported, "\(error)")))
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

    private func host() -> Result<UIViewController, NativeUIError> {
        hostWindow().flatMap { window in
            guard let top = window.topViewController else {
                return .failure(NativeUIError(.noPresenter, "The window has no root view controller."))
            }
            return .success(top)
        }
    }
}

extension NativeUI {
    /// Shows an alert. Completes with the tapped action's index, or `nil` for cancel.
    public func alert(
        _ request: AlertRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<Int?, NativeUIError>) -> Void
    ) {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.alert.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows an alert and returns the tapped action's index, or `nil` for cancel.
    public func alert(_ request: AlertRequest, theme: NativeUITheme? = nil) async throws -> Int? {
        try await withCheckedThrowingContinuation { continuation in
            alert(request, theme: theme) { continuation.resume(with: $0) }
        }
    }
}
#endif
