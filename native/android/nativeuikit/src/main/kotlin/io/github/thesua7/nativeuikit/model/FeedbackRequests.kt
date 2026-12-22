package io.github.thesua7.nativeuikit.model

import java.io.File

/** Content for the system share sheet. Completes with the chosen target, or `null` when dismissed. */
private fun isAbsoluteUrl(value: String): Boolean =
    runCatching { java.net.URI(value) }.getOrNull()?.let { !it.scheme.isNullOrEmpty() } == true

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
        Validation.require(url.isNullOrBlank() || isAbsoluteUrl(url)) { "url must be an absolute URL, e.g. https://example.com." }
    }
}

/** Visual style of a toast. */
public enum class ToastStyle { INFO, SUCCESS, ERROR }

/** A short message at the edge of the screen. Completes with `true` if its action was tapped. */
public data class ToastRequest(
    public val message: String,
    public val style: ToastStyle = ToastStyle.INFO,
    public val long: Boolean = false,
    public val actionTitle: String? = null,
    /** Which edge it shows at; `null` is the platform default (Android bottom, iOS top). */
    public val position: ToastPosition? = null,
    /** Extra distance in dp from that edge, e.g. to clear a bottom navigation bar or a FAB. */
    public val offset: Float = 0f,
    /** Waits for the visible toast to close instead of replacing it. */
    public val queues: Boolean = false,
) {
    /** Milliseconds on screen: 4 s short, 10 s long or with an action. */
    public val durationMs: Int get() = if (actionTitle != null || long) LONG_MS else SHORT_MS

    public fun validate() {
        Validation.require(message.isNotBlank()) { "A toast needs a message." }
        Validation.require(actionTitle == null || actionTitle.isNotBlank()) { "actionTitle must not be empty." }
        Validation.require(offset >= 0f && offset.isFinite()) { "offset must be zero or positive." }
    }

    private companion object {
        const val SHORT_MS = 4000
        const val LONG_MS = 10000
    }
}

/** How the loading HUD behaves. */
public data class LoadingOptions(
    /** Hides the HUD on its own after this many milliseconds; `null` waits for `hideLoading`. */
    public val timeoutMs: Long? = DEFAULT_TIMEOUT_MS,
    /** Shows a Cancel button and lets back close the HUD. */
    public val cancellable: Boolean = false,
) {
    public fun validate() {
        Validation.require(timeoutMs == null || timeoutMs > 0) { "timeout must be positive." }
    }

    public companion object {
        /** 30 s: long enough for slow networks, short enough that a missed hide never locks the app. */
        public const val DEFAULT_TIMEOUT_MS: Long = 30_000
    }
}

/** Why the HUD closed without `hideLoading`. */
public enum class LoadingEnd { TIMED_OUT, CANCELLED }

/** The edge a toast shows at. */
public enum class ToastPosition { TOP, BOTTOM }

/** Kinds of haptic feedback. They follow the user's system haptics setting. */
public enum class Haptic { LIGHT, MEDIUM, HEAVY, SELECTION, SUCCESS, WARNING, ERROR }
