package io.github.thesua7.nativeuikit.core

/** Something on screen that can be closed by the library. */
public fun interface Dismissible {
    /** Closes the UI without running its result callback. */
    public fun dismiss()
}

/** A submitted request that can be closed on its own. */
public fun interface Cancellable {
    /** Closes the UI (or drops the queued request); the caller completes with `null`. Safe to repeat. */
    public fun cancel()

    public companion object {
        /** A handle with nothing to cancel. */
        public val NONE: Cancellable = Cancellable { }
    }
}

/**
 * Shows one modal at a time and applies a [PresentationPolicy] to new requests.
 * Not thread-safe: use it from the main thread only.
 */
public class ModalQueue {
    private class Entry(
        val start: (finish: () -> Unit) -> Dismissible?,
        val cancel: () -> Unit,
    ) {
        var handle: Dismissible? = null
    }

    private var active: Entry? = null
    private val pending = ArrayDeque<Entry>()

    /** Whether a modal is visible. */
    public val isBusy: Boolean get() = active != null

    /** Number of requests waiting. */
    public val pendingCount: Int get() = pending.size

    /**
     * Submits a modal. [start] shows it and calls `finish` once it closed; it returns `null` if
     * nothing was shown. [cancel] completes the caller with `null` if the modal is dropped.
     *
     * @return a handle that closes this request alone.
     * @throws NativeUIException with code `BUSY` when [policy] is `REJECT` and a modal is visible.
     */
    public fun submit(
        policy: PresentationPolicy,
        start: (finish: () -> Unit) -> Dismissible?,
        cancel: () -> Unit,
    ): Cancellable {
        val entry = Entry(start, cancel)
        val ticket = Cancellable { cancel(entry) }
        val current = active
        if (current == null) {
            run(entry)
            return ticket
        }
        when (policy) {
            PresentationPolicy.QUEUE -> pending.addLast(entry)
            PresentationPolicy.REJECT -> throw NativeUIException(NativeUIException.Code.BUSY, "Another modal is visible.")
            PresentationPolicy.REPLACE -> {
                active = null
                current.handle?.dismiss()
                current.cancel()
                run(entry)
            }
        }
        return ticket
    }

    /** Closes one request: drops it if waiting, or dismisses it and starts the next one. */
    private fun cancel(entry: Entry) {
        if (pending.remove(entry)) {
            entry.cancel()
            return
        }
        if (active !== entry) return
        active = null
        entry.handle?.dismiss()
        entry.cancel()
        pending.removeFirstOrNull()?.let(::run)
    }

    /** Dismisses the visible modal and drops waiting ones; all complete with `null`. */
    public fun cancelAll() {
        val dropped = pending.toList()
        pending.clear()
        dropped.forEach { it.cancel() }
        active?.let {
            active = null
            it.handle?.dismiss()
            it.cancel()
        }
    }

    private fun run(entry: Entry) {
        active = entry
        entry.handle = entry.start { finished(entry) }
        if (entry.handle == null && active === entry) finished(entry)
    }

    private fun finished(entry: Entry) {
        if (active !== entry) return
        active = null
        pending.removeFirstOrNull()?.let(::run)
    }
}
