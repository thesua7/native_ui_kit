package io.github.thesua7.nativeuikit.model

/** Keyboard layout for text input. */
public enum class KeyboardType {
    TEXT,
    EMAIL,
    NUMBER,
    DECIMAL,
    PHONE,
    URL,
}

/** A dialog with one text field. Completes with the entered text, or `null` for cancel. */
public data class TextInputRequest(
    public val title: String?,
    public val message: String? = null,
    public val placeholder: String? = null,
    public val initialText: String? = null,
    public val keyboard: KeyboardType = KeyboardType.TEXT,
    /** Hides the typed text and sets `FLAG_SECURE` on the dialog window (no screenshots). */
    public val isSecure: Boolean = false,
    /** Maximum number of characters; `null` means no limit. */
    public val maxLength: Int? = null,
    public val confirmTitle: String? = null,
    public val cancelTitle: String? = null,
    /** Validation rules; the confirm button is disabled while the text fails them. */
    public val rules: TextInputRules = TextInputRules(),
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.require(!title.isNullOrBlank() || !message.isNullOrBlank()) {
            "A text input needs a title or a message."
        }
        maxLength?.let { max ->
            Validation.require(max > 0) { "maxLength must be positive." }
            Validation.require((initialText?.length ?: 0) <= max) { "initialText is longer than maxLength." }
        }
        if (!rules.isEmpty) TextInputValidator(rules, maxLength)
    }
}
