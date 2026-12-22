package io.github.thesua7.nativeuikit.model

import java.text.BreakIterator

/**
 * Text helpers shared by both text input paths. Lengths are user-perceived characters (grapheme
 * clusters), the same unit iOS uses: "👍🏽" and "ক্ষ" each count as one.
 */
public object TextFormat {
    /** Number of user-perceived characters in [text]. */
    public fun graphemeCount(text: CharSequence): Int {
        if (text.isEmpty()) return 0
        val iterator = BreakIterator.getCharacterInstance()
        iterator.setText(text.toString())
        var count = 0
        while (iterator.next() != BreakIterator.DONE) count++
        return count
    }

    /** The first [max] user-perceived characters of [text]. */
    public fun prefixGraphemes(
        text: CharSequence,
        max: Int,
    ): String {
        val string = text.toString()
        val iterator = BreakIterator.getCharacterInstance()
        iterator.setText(string)
        var end = 0
        repeat(max) {
            val next = iterator.next()
            if (next == BreakIterator.DONE) return string
            end = next
        }
        return string.substring(0, end)
    }

    /**
     * The text as the caller receives it: for number, decimal and phone keyboards every Unicode
     * digit (e.g. Bengali ০–৯) becomes ASCII, and for decimal the separator (`,` or the locale's)
     * becomes `.`.
     */
    public fun normalize(
        text: String,
        keyboard: KeyboardType,
        decimalSeparator: Char = localeDecimalSeparator(),
    ): String =
        when (keyboard) {
            KeyboardType.NUMBER, KeyboardType.PHONE -> asciiDigits(text)
            KeyboardType.DECIMAL ->
                asciiDigits(text).map { if (it == ',' || it == decimalSeparator) '.' else it }.joinToString("")
            else -> text
        }

    /**
     * Drops characters the keyboard type does not allow (paste included): number keeps digits,
     * decimal keeps digits and one separator. Other types are unchanged.
     */
    public fun filter(
        text: String,
        keyboard: KeyboardType,
        decimalSeparator: Char = localeDecimalSeparator(),
    ): String =
        when (keyboard) {
            KeyboardType.NUMBER -> text.filter(Character::isDigit)
            KeyboardType.DECIMAL -> {
                var seenSeparator = false
                text
                    .filter { char ->
                        when {
                            Character.isDigit(char) -> true
                            (char == '.' || char == ',' || char == decimalSeparator) && !seenSeparator -> {
                                seenSeparator = true
                                true
                            }
                            else -> false
                        }
                    }
            }
            else -> text
        }

    /** The current locale's decimal separator. */
    public fun localeDecimalSeparator(): Char =
        java.text.DecimalFormatSymbols
            .getInstance()
            .decimalSeparator

    private fun asciiDigits(text: String): String =
        buildString(text.length) {
            for (char in text) {
                val digit = Character.digit(char, 10)
                append(if (Character.isDigit(char) && digit >= 0) '0' + digit else char)
            }
        }
}
