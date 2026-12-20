import Foundation

/// A typed failure reported by NativeUIKit. Cancellation is never an error: cancelled calls complete with `nil`.
public struct NativeUIError: Error, Equatable, Sendable, CustomStringConvertible {
    /// A stable, platform-independent error code.
    public enum Code: String, Sendable {
        /// The request contains an invalid value.
        case invalidArgument = "invalid_argument"
        /// No window or view controller is available to present from.
        case noPresenter = "no_presenter"
        /// The app is in the background, so UI is not presented.
        case appInBackground = "app_in_background"
        /// Another modal is visible and the presentation policy is `reject`.
        case busy
        /// The feature is not available on this OS version or host.
        case unsupported
    }

    /// The error code.
    public let code: Code
    /// A developer-facing explanation. It never contains user input.
    public let message: String

    /// Creates an error.
    public init(_ code: Code, _ message: String) {
        self.code = code
        self.message = message
    }

    public var description: String { "\(code.rawValue): \(message)" }

    static func invalid(_ message: String) -> NativeUIError { NativeUIError(.invalidArgument, message) }
}
