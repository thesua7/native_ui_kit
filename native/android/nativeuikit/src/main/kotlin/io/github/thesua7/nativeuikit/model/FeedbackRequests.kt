package io.github.thesua7.nativeuikit.model

import java.io.File

/** Content for the system share sheet. Completes with the chosen target, or `null` when dismissed. */
public data class ShareRequest(
    public val text: String? = null,
    public val url: String? = null,
    /** Absolute paths of files to share. They are shared with temporary read grants only. */
    public val files: List<String> = emptyList(),
    /** MIME type of the files; guessed from the file extension when `null`. */
    public val mimeType: String? = null,
    public val subject: String? = null,
    /** Where the share was started from (used by iPad popovers; ignored on Android). */
    public val anchor: AnchorRect? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.require(!text.isNullOrBlank() || !url.isNullOrBlank() || files.isNotEmpty()) {
            "Share needs text, a URL or at least one file."
        }
        Validation.require(files.all { File(it).isFile }) { "Every file must exist and be a regular file." }
    }
}

/** Visual style of a toast. */
public enum class ToastStyle { INFO, SUCCESS, ERROR }

/** A short message at the edge of the screen. Completes with `true` if its action was tapped. */
public data class ToastRequest(
    public val message: String,
    public val style: ToastStyle = ToastStyle.INFO,
    /** Show for about 4 s instead of about 2 s (ignored while an action is shown: then about 6 s). */
    public val long: Boolean = false,
    public val actionTitle: String? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.require(message.isNotBlank()) { "A toast needs a message." }
        Validation.require(actionTitle == null || actionTitle.isNotBlank()) { "actionTitle must not be empty." }
    }
}

/** Kinds of haptic feedback. They follow the user's system haptics setting. */
public enum class Haptic { LIGHT, MEDIUM, HEAVY, SELECTION, SUCCESS, WARNING, ERROR }
