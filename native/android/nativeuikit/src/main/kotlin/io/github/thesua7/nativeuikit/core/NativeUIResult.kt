package io.github.thesua7.nativeuikit.core

/** The outcome of a call: a value (`null` when cancelled) or a [NativeUIException]. */
public sealed interface NativeUIResult<out T> {
    /** The call finished. [value] is `null` when the user cancelled. */
    public data class Success<out T>(
        public val value: T?,
    ) : NativeUIResult<T>

    /** The call failed before or while presenting. */
    public data class Failure(
        public val error: NativeUIException,
    ) : NativeUIResult<Nothing>
}

/** Receives the result of a call, always on the main thread and exactly once. */
public fun interface ResultCallback<in T> {
    /** Called once with the outcome. */
    public fun onResult(result: NativeUIResult<T>)
}
