package io.github.thesua7.nativeuikit.core

/**
 * A typed failure reported by NativeUIKit. Cancellation is never an error: cancelled calls
 * complete with `null`.
 */
public class NativeUIException(
    public val code: Code,
    message: String,
) : Exception(message) {
    /** Stable, platform-independent error codes. */
    public enum class Code(
        public val value: String,
    ) {
        /** The request contains an invalid value. */
        INVALID_ARGUMENT("invalid_argument"),

        /** No activity is available to present from. */
        NO_PRESENTER("no_presenter"),

        /** The app is in the background, so UI is not presented. */
        APP_IN_BACKGROUND("app_in_background"),

        /** Another modal is visible and the policy is [PresentationPolicy.REJECT]. */
        BUSY("busy"),

        /** The feature is not available on this OS version or host activity. */
        UNSUPPORTED("unsupported"),
    }

    internal companion object {
        fun invalid(message: String): NativeUIException = NativeUIException(Code.INVALID_ARGUMENT, message)
    }
}
