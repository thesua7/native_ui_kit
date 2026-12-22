import Foundation

/// Text helpers for text input. Lengths are user-perceived characters (`String.count`), the same
/// unit the Android core uses.
public enum TextFormat {
    /// The text as the caller receives it: for number, decimal and phone keyboards every Unicode
    /// digit (e.g. Bengali ০–৯) becomes ASCII, and for decimal the separator (`,` or the locale's)
    /// becomes `.`.
    public static func normalize(
        _ text: String, keyboard: KeyboardType, decimalSeparator: Character = localeDecimalSeparator
    ) -> String {
        switch keyboard {
        case .number, .phone:
            return asciiDigits(text)
        case .decimal:
            return String(asciiDigits(text).map { $0 == "," || $0 == decimalSeparator ? "." : $0 })
        case .text, .email, .url:
            return text
        }
    }

    /// Drops characters the keyboard type does not allow (paste included, and iPad's full
    /// keyboard): number keeps digits, decimal keeps digits and one separator.
    public static func filter(
        _ text: String, keyboard: KeyboardType, decimalSeparator: Character = localeDecimalSeparator
    ) -> String {
        switch keyboard {
        case .number:
            return text.filter(\.isDecimalDigit)
        case .decimal:
            var seenSeparator = false
            return text.filter { char in
                if char.isDecimalDigit { return true }
                guard char == "." || char == "," || char == decimalSeparator, !seenSeparator else { return false }
                seenSeparator = true
                return true
            }
        case .text, .email, .url, .phone:
            return text
        }
    }

    /// The current locale's decimal separator.
    public static var localeDecimalSeparator: Character {
        Locale.current.decimalSeparator?.first ?? "."
    }

    private static func asciiDigits(_ text: String) -> String {
        String(text.map { char -> Character in
            guard char.isDecimalDigit, let value = char.wholeNumberValue else { return char }
            return Character(String(value))
        })
    }
}

extension Character {
    /// A single Unicode decimal digit (any script).
    var isDecimalDigit: Bool {
        unicodeScalars.count == 1 && unicodeScalars.first.map(CharacterSet.decimalDigits.contains) == true
    }
}
