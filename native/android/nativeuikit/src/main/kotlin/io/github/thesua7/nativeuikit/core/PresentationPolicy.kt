package io.github.thesua7.nativeuikit.core

/** What happens when a modal is requested while another one is visible. */
public enum class PresentationPolicy {
    /** Wait until the visible modal closes, then show the new one (default). */
    QUEUE,

    /** Dismiss the visible modal (it completes with `null`) and show the new one. */
    REPLACE,

    /** Fail the new request with [NativeUIException.Code.BUSY]. */
    REJECT,
}
