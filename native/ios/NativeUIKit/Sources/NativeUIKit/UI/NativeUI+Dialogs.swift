#if canImport(UIKit)
import UIKit

extension NativeUI {
    /// Shows an alert. Completes with the tapped action's index, or `nil` for cancel.
    @discardableResult
    public func alert(
        _ request: AlertRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<Int?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.alert.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows an alert and returns the tapped action's index, or `nil` for cancel.
    public func alert(_ request: AlertRequest, theme: NativeUITheme? = nil) async throws -> Int? {
        try await awaitingModal { alert(request, theme: theme, completion: $0) }
    }

    /// Shows an action sheet. Completes with the chosen item's index, or `nil` for cancel.
    @discardableResult
    public func actionSheet(
        _ request: ActionSheetRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<Int?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.actionSheet.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows an action sheet and returns the chosen item's index, or `nil` for cancel.
    public func actionSheet(_ request: ActionSheetRequest, theme: NativeUITheme? = nil) async throws -> Int? {
        try await awaitingModal { actionSheet(request, theme: theme, completion: $0) }
    }

    /// Shows a text input dialog. Completes with the text, or `nil` for cancel.
    @discardableResult
    public func textInput(
        _ request: TextInputRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<String?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.textInput.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a text input dialog and returns the text, or `nil` for cancel.
    public func textInput(_ request: TextInputRequest, theme: NativeUITheme? = nil) async throws -> String? {
        try await awaitingModal { textInput(request, theme: theme, completion: $0) }
    }

    /// Shows a menu anchored to a rectangle. Completes with the chosen index, or `nil` when dismissed.
    @discardableResult
    public func contextMenu(
        _ request: ContextMenuRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<Int?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.contextMenu.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a menu anchored to a rectangle and returns the chosen index, or `nil`.
    public func contextMenu(_ request: ContextMenuRequest, theme: NativeUITheme? = nil) async throws -> Int? {
        try await awaitingModal { contextMenu(request, theme: theme, completion: $0) }
    }

    /// Like `awaiting`, and cancelling the task closes the modal (the call returns `nil`).
    func awaitingModal<Value: Sendable>(
        _ start: (@escaping (Result<Value, NativeUIError>) -> Void) -> Cancellable
    ) async throws -> Value {
        let box = CancelBox()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                box.set(start { continuation.resume(with: $0) })
            }
        } onCancel: {
            Task { @MainActor in box.cancel() }
        }
    }

    func awaiting<Value: Sendable>(
        _ start: (@escaping (Result<Value, NativeUIError>) -> Void) -> Void
    ) async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            start { continuation.resume(with: $0) }
        }
    }
}
/// Holds a modal's handle for task cancellation, which may arrive before the handle exists.
@MainActor
final class CancelBox: Sendable {
    private var handle: Cancellable?
    private var isCancelled = false

    func set(_ handle: Cancellable) {
        self.handle = handle
        if isCancelled { handle.cancel() }
    }

    func cancel() {
        isCancelled = true
        handle?.cancel()
    }
}
#endif
