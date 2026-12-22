#if canImport(UIKit)
import StoreKit
import UIKit

extension NativeUI {
    /// Shows the share sheet. Completes with the chosen activity type, or `nil` when dismissed.
    @discardableResult
    public func share(
        _ request: ShareRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<String?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.share.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows the share sheet and returns the chosen activity type, or `nil` when dismissed.
    public func share(_ request: ShareRequest, theme: NativeUITheme? = nil) async throws -> String? {
        try await awaitingModal { share(request, theme: theme, completion: $0) }
    }

    /// Shows a banner at the top. Completes with `true` if its action was tapped.
    public func toast(
        _ request: ToastRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<Bool, NativeUIError>) -> Void
    ) {
        do {
            try request.validate()
            let window = try hostWindow().get()
            toaster.show(request, theme: self.theme.merged(with: theme), over: window) { completion(.success($0)) }
        } catch {
            completion(.failure(error as? NativeUIError ?? NativeUIError(.unsupported, "\(error)")))
        }
    }

    /// Shows a blocking progress overlay until ``hideLoading()``. Calling it again updates the message.
    /// It appears after a 0.3 s grace time, stays at least 0.5 s, and closes on its own after
    /// `options.timeout`; `onEnd` reports a timeout or a cancel by the user.
    public func showLoading(
        message: String? = nil, theme: NativeUITheme? = nil,
        options: LoadingOptions = LoadingOptions(), onEnd: ((LoadingEnd) -> Void)? = nil
    ) throws {
        try options.validate()
        let window = try hostWindow().get()
        if !hud.show(message: message, theme: self.theme.merged(with: theme), over: window,
                     options: options, onEnd: onEnd) {
            throw NativeUIError(.noPresenter, "The window has no scene.")
        }
        hud.setSuspended(isModalBusy)
    }

    /// Hides the progress overlay, if any.
    public func hideLoading() {
        hud.hide()
    }

    /// Plays haptic feedback.
    public func haptic(_ haptic: Haptic) {
        Haptics.perform(haptic)
    }

    /// Asks the system to show the App Store review prompt. The system decides whether it appears.
    /// Returns `false` when there is no window scene to ask in.
    @discardableResult
    public func requestReview() throws -> Bool {
        guard let scene = try hostWindow().get().windowScene else { return false }
        if #available(iOS 16.0, *) {
            AppStore.requestReview(in: scene)
        } else {
            SKStoreReviewController.requestReview(in: scene)
        }
        return true
    }
}
#endif
