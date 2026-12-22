/// Something on screen that can be closed by the library.
@MainActor
public protocol Dismissible: AnyObject {
    /// Closes the UI without running any of its result callbacks.
    func dismiss()
}

/// A submitted request that can be closed on its own.
@MainActor
public protocol Cancellable: AnyObject {
    /// Closes the UI (or drops the queued request); the caller completes with `nil`. Safe to call
    /// more than once and after the request finished.
    func cancel()
}

/// Runs its body on the first ``cancel()`` only.
@MainActor
final class BlockCancellable: Cancellable {
    private var body: (() -> Void)?

    init(_ body: @escaping () -> Void) {
        self.body = body
    }

    /// A handle with nothing to cancel.
    static var none: BlockCancellable { BlockCancellable {} }

    func cancel() {
        let body = self.body
        self.body = nil
        body?()
    }
}

/// Shows one modal at a time and applies a ``PresentationPolicy`` to new requests.
@MainActor
public final class ModalQueue {
    /// Starts a modal. Call `finish` once the modal has closed. Return `nil` if nothing was shown.
    public typealias Start = (_ finish: @escaping @MainActor () -> Void) -> Dismissible?

    private final class Entry {
        let start: Start
        let cancel: () -> Void
        var handle: Dismissible?

        init(start: @escaping Start, cancel: @escaping () -> Void) {
            self.start = start
            self.cancel = cancel
        }
    }

    private var active: Entry?
    private var pending: [Entry] = []

    /// Creates an empty queue.
    public init() {}

    /// Whether a modal is visible.
    public var isBusy: Bool { active != nil }

    /// Number of requests waiting.
    public var pendingCount: Int { pending.count }

    /// Submits a modal. `cancel` completes the caller with `nil` if the modal is dropped or replaced.
    /// - Returns: A handle that closes this request alone.
    /// - Throws: ``NativeUIError`` with code `busy` when `policy` is `reject` and a modal is visible.
    @discardableResult
    public func submit(
        policy: PresentationPolicy,
        start: @escaping Start,
        cancel: @escaping () -> Void
    ) throws -> Cancellable {
        let entry = Entry(start: start, cancel: cancel)
        let ticket = BlockCancellable { [weak self, weak entry] in
            guard let self, let entry else { return }
            self.cancel(entry)
        }
        guard let current = active else {
            run(entry)
            return ticket
        }
        switch policy {
        case .queue:
            pending.append(entry)
        case .reject:
            throw NativeUIError(.busy, "Another modal is visible.")
        case .replace:
            active = nil
            current.handle?.dismiss()
            current.cancel()
            run(entry)
        }
        return ticket
    }

    /// Closes one request: drops it if waiting, or dismisses it and starts the next one.
    private func cancel(_ entry: Entry) {
        if let index = pending.firstIndex(where: { $0 === entry }) {
            pending.remove(at: index)
            entry.cancel()
            return
        }
        guard active === entry else { return }
        active = nil
        entry.handle?.dismiss()
        entry.cancel()
        guard !pending.isEmpty else { return }
        run(pending.removeFirst())
    }

    /// Dismisses the visible modal and drops waiting ones; all complete with `nil`.
    public func cancelAll() {
        let dropped = pending
        pending.removeAll()
        dropped.forEach { $0.cancel() }
        if let current = active {
            active = nil
            current.handle?.dismiss()
            current.cancel()
        }
    }

    private func run(_ entry: Entry) {
        active = entry
        entry.handle = entry.start { [weak self, weak entry] in
            guard let self, let entry else { return }
            self.finished(entry)
        }
        if entry.handle == nil, active === entry {
            finished(entry)
        }
    }

    private func finished(_ entry: Entry) {
        guard active === entry else { return }
        active = nil
        guard !pending.isEmpty else { return }
        run(pending.removeFirst())
    }
}
