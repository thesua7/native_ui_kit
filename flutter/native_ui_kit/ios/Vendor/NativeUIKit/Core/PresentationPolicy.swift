/// What happens when a modal is requested while another one is visible.
public enum PresentationPolicy: String, Sendable, CaseIterable {
    /// Wait until the visible modal closes, then show the new one (default).
    case queue
    /// Dismiss the visible modal (it completes with `nil`) and show the new one.
    case replace
    /// Fail the new request with ``NativeUIError/Code/busy``.
    case reject
}
