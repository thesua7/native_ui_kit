package io.github.thesua7.nativeuikit.model

/** Role of a dialog button. */
public enum class ActionStyle {
    DEFAULT,

    /** Closes without a choice; the call completes with `null`. */
    CANCEL,

    /** A destructive choice, shown in the error color. */
    DESTRUCTIVE,
}

/** A button in an alert. */
public data class DialogAction(
    public val title: String,
    public val style: ActionStyle = ActionStyle.DEFAULT,
)

/**
 * An alert / confirm dialog. Completes with the index of the tapped non-cancel action, or `null`.
 * With no actions a single "OK" button is shown.
 */
public data class AlertRequest(
    public val title: String?,
    public val message: String? = null,
    public val actions: List<DialogAction> = emptyList(),
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.require(!title.isNullOrBlank() || !message.isNullOrBlank()) {
            "An alert needs a title or a message."
        }
        Validation.actions(actions)
    }
}
