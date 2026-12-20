package io.github.thesua7.nativeuikit.core

import java.util.concurrent.atomic.AtomicReference

/** Wraps a callback so it runs at most once; later calls are ignored. Thread-safe. */
public class OnceCallback<T>(
    callback: (T) -> Unit,
) {
    private val target = AtomicReference(callback)

    /** Whether the callback already ran. */
    public val isCompleted: Boolean get() = target.get() == null

    /** Runs the callback if it has not run yet. */
    public operator fun invoke(value: T) {
        target.getAndSet(null)?.invoke(value)
    }
}
