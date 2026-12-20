package io.github.thesua7.nativeuikit.flutter

import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.core.PresentationPolicy
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.model.NativeUITheme
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/** Type mapping between Pigeon messages and the native core. No UI logic lives here. */
internal object Mapping {
    fun theme(message: ThemeMessage?): NativeUITheme? =
        message?.let { NativeUITheme(it.tintArgb?.toInt(), appearance(it.appearance)) }

    fun policy(message: PolicyMessage): PresentationPolicy =
        when (message) {
            PolicyMessage.QUEUE -> PresentationPolicy.QUEUE
            PolicyMessage.REPLACE -> PresentationPolicy.REPLACE
            PolicyMessage.REJECT -> PresentationPolicy.REJECT
        }

    fun alert(message: AlertMessage): AlertRequest = AlertRequest(message.title, message.message, message.actions.map(::action))

    private fun action(message: DialogActionMessage): DialogAction =
        DialogAction(
            message.title,
            when (message.style) {
                ActionStyleMessage.NORMAL -> ActionStyle.DEFAULT
                ActionStyleMessage.CANCEL -> ActionStyle.CANCEL
                ActionStyleMessage.DESTRUCTIVE -> ActionStyle.DESTRUCTIVE
            },
        )

    private fun appearance(message: AppearanceMessage): Appearance =
        when (message) {
            AppearanceMessage.SYSTEM -> Appearance.SYSTEM
            AppearanceMessage.LIGHT -> Appearance.LIGHT
            AppearanceMessage.DARK -> Appearance.DARK
        }
}

/** Suspends until a core callback completes; failures become [FlutterError] with the core's code. */
internal suspend fun <T> awaitResult(start: ((NativeUIResult<T>) -> Unit) -> Unit): T? =
    suspendCancellableCoroutine { continuation ->
        start { result ->
            if (!continuation.isActive) return@start
            when (result) {
                is NativeUIResult.Success -> continuation.resume(result.value)
                is NativeUIResult.Failure -> continuation.resumeWithException(result.error.toFlutterError())
            }
        }
    }

private fun NativeUIException.toFlutterError(): FlutterError = FlutterError(code.value, message)
