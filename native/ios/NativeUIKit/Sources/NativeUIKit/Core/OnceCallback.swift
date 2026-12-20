/// Wraps a callback so it runs at most once; later calls are ignored.
@MainActor
public final class OnceCallback<Value> {
    private var callback: ((Value) -> Void)?

    /// Creates a guard around `callback`.
    public init(_ callback: @escaping (Value) -> Void) {
        self.callback = callback
    }

    /// Whether the callback already ran.
    public var isCompleted: Bool { callback == nil }

    /// Runs the callback if it has not run yet.
    public func callAsFunction(_ value: Value) {
        guard let callback else { return }
        self.callback = nil
        callback(value)
    }
}
