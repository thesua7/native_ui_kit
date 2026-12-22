import Foundation

/// Optional rules for a text input. The confirm button stays disabled until the text passes.
///
/// Rules are checked in order: `required`, `minLength`, `pattern`. Whitespace-only text counts as
/// empty. When the field is not required, empty text is valid and the other rules are skipped.
public struct TextInputRules: Equatable, Sendable {
    /// Text must not be empty or whitespace-only.
    public var required: Bool
    /// Shown while `required` fails. Must not be blank when `required` is set.
    public var requiredError: String?
    /// Minimum number of user-perceived characters (grapheme clusters), counted as typed.
    public var minLength: Int?
    /// Shown while `minLength` fails.
    public var minLengthError: String?
    /// A regular expression (ICU syntax) that the whole text must match.
    public var pattern: String?
    /// Shown while `pattern` fails.
    public var patternError: String?

    /// Creates rules; the default has none.
    public init(
        required: Bool = false,
        requiredError: String? = nil,
        minLength: Int? = nil,
        minLengthError: String? = nil,
        pattern: String? = nil,
        patternError: String? = nil
    ) {
        self.required = required
        self.requiredError = requiredError
        self.minLength = minLength
        self.minLengthError = minLengthError
        self.pattern = pattern
        self.patternError = patternError
    }

    /// Whether any rule is set.
    public var isEmpty: Bool { !required && minLength == nil && pattern == nil }
}

/// Checks text against ``TextInputRules``. The pattern is compiled once, in `init`.
public struct TextInputValidator {
    /// The result of a check.
    public enum Outcome: Equatable {
        case valid
        /// The first failing rule's error text, or `nil` if it has none.
        case invalid(String?)
    }

    private let rules: TextInputRules
    private let regex: NSRegularExpression?

    /// Compiles the rules.
    /// - Throws: ``NativeUIError`` `invalid_argument` for an invalid regex, a negative
    ///   `minLength`, `minLength` above `maxLength`, or `required` without an error text.
    public init(_ rules: TextInputRules, maxLength: Int? = nil) throws {
        if rules.required && rules.requiredError.isBlank {
            throw NativeUIError.invalid("requiredError must not be empty when required is set.")
        }
        if let minLength = rules.minLength {
            if minLength < 0 { throw NativeUIError.invalid("minLength must not be negative.") }
            if let maxLength, minLength > maxLength {
                throw NativeUIError.invalid("minLength is greater than maxLength.")
            }
        }
        if let pattern = rules.pattern {
            do {
                // Whole-text match, like Kotlin's `Regex.matches`: `a|ab` accepts "ab" on both platforms.
                regex = try NSRegularExpression(pattern: "\\A(?:\(pattern))\\z")
            } catch {
                throw NativeUIError.invalid("pattern is not a valid regular expression.")
            }
        } else {
            regex = nil
        }
        self.rules = rules
    }

    /// Checks `text` as typed.
    public func check(_ text: String) -> Outcome {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return rules.required ? .invalid(rules.requiredError) : .valid
        }
        if let minLength = rules.minLength, text.count < minLength {
            return .invalid(rules.minLengthError)
        }
        if let regex {
            let range = NSRange(text.startIndex..., in: text)
            if regex.firstMatch(in: text, range: range) == nil { return .invalid(rules.patternError) }
        }
        return .valid
    }
}
