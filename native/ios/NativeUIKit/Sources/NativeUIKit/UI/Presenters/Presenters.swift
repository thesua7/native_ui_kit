#if canImport(UIKit)
/// The presenter used for each component. Replace one to customize or fake it in tests.
@MainActor
public struct Presenters {
    public var alert: AlertPresenting

    /// Creates the default set of system presenters.
    public init(alert: AlertPresenting = AlertPresenter()) {
        self.alert = alert
    }
}
#endif
