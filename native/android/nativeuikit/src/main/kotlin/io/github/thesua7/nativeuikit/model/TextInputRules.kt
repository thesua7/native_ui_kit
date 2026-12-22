package io.github.thesua7.nativeuikit.model

/**
 * Optional rules for a text input. The confirm button stays disabled until the text passes.
 *
 * Rules are checked in order: [required], [minLength], [pattern]. Whitespace-only text counts as
 * empty. When the field is not required, empty text is valid and the other rules are skipped.
 */
public data class TextInputRules(
    /** Text must not be empty or whitespace-only. */
    public val required: Boolean = false,
    /** Shown while [required] fails. Must not be blank when [required] is set. */
    public val requiredError: String? = null,
    /** Minimum number of user-perceived characters (grapheme clusters), counted as typed. */
    public val minLength: Int? = null,
    /** Shown while [minLength] fails. */
    public val minLengthError: String? = null,
    /** A regular expression (Java syntax) that the whole text must match. */
    public val pattern: String? = null,
    /** Shown while [pattern] fails. */
    public val patternError: String? = null,
) {
    /** Whether any rule is set. */
    public val isEmpty: Boolean get() = !required && minLength == null && pattern == null
}

/** The result of [TextInputValidator.check]. */
public sealed interface TextCheck {
    /** The text passes every rule. */
    public data object Valid : TextCheck

    /** The first failing rule's [error] text, or `null` if it has none. */
    public data class Invalid(
        public val error: String?,
    ) : TextCheck
}

/**
 * Checks text against [TextInputRules]. The pattern is compiled once, here.
 *
 * Throws [io.github.thesua7.nativeuikit.core.NativeUIException] (`invalid_argument`) for an
 * invalid regex, a negative `minLength`, `minLength` above [maxLength], or `required` without
 * an error text.
 */
public class TextInputValidator(
    private val rules: TextInputRules,
    maxLength: Int? = null,
) {
    private val regex: Regex?

    init {
        Validation.require(!rules.required || !rules.requiredError.isNullOrBlank()) {
            "requiredError must not be empty when required is set."
        }
        rules.minLength?.let { min ->
            Validation.require(min >= 0) { "minLength must not be negative." }
            Validation.require(maxLength == null || min <= maxLength) { "minLength is greater than maxLength." }
        }
        regex =
            rules.pattern?.let { pattern ->
                val compiled = runCatching { Regex(pattern) }.getOrNull()
                Validation.require(compiled != null) { "pattern is not a valid regular expression." }
                compiled
            }
    }

    /** Checks [text] as typed. */
    public fun check(text: String): TextCheck {
        val min = rules.minLength
        return when {
            text.isBlank() -> if (rules.required) TextCheck.Invalid(rules.requiredError) else TextCheck.Valid
            min != null && TextFormat.graphemeCount(text) < min -> TextCheck.Invalid(rules.minLengthError)
            regex != null && !regex.matches(text) -> TextCheck.Invalid(rules.patternError)
            else -> TextCheck.Valid
        }
    }
}
