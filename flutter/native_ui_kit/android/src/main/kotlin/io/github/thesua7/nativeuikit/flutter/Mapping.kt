package io.github.thesua7.nativeuikit.flutter

import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.Cancellable
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.core.PresentationPolicy
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.AnchorRect
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.model.KeyboardType
import io.github.thesua7.nativeuikit.model.MenuItem
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TextContentType
import io.github.thesua7.nativeuikit.model.TextInputRules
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

    fun actionSheet(message: ActionSheetMessage): ActionSheetRequest =
        ActionSheetRequest(
            message.title,
            message.message,
            message.items.map(::item),
            message.cancelTitle,
            message.anchor?.let(::rect),
        )

    fun textInput(message: TextInputMessage): TextInputRequest =
        TextInputRequest(
            title = message.title,
            message = message.message,
            placeholder = message.placeholder,
            initialText = message.initialText,
            keyboard = KeyboardType.valueOf(message.keyboard.name),
            isSecure = message.secure,
            maxLength = message.maxLength?.toInt(),
            confirmTitle = message.confirmTitle,
            cancelTitle = message.cancelTitle,
            rules =
                TextInputRules(
                    required = message.required,
                    requiredError = message.requiredError,
                    minLength = message.minLength?.toInt(),
                    minLengthError = message.minLengthError,
                    pattern = message.pattern,
                    patternError = message.patternError,
                ),
            label = message.label,
            contentType = message.contentType?.let { TextContentType.entries[it.ordinal] },
        )

    fun contextMenu(message: ContextMenuMessage): ContextMenuRequest = ContextMenuRequest(message.items.map(::item), rect(message.anchor))

    private fun item(message: MenuItemMessage): MenuItem = MenuItem(message.title, message.androidIcon, message.destructive)

    fun rect(message: RectMessage): AnchorRect = AnchorRect(message.x, message.y, message.width, message.height)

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

/**
 * Like [awaitResult] for a modal: the call is registered under [requestId] in [requests] so Dart
 * can close it alone, and a cancelled coroutine closes it too.
 */
internal suspend fun <T> awaitModal(
    requestId: String?,
    requests: MutableMap<String, Cancellable>,
    start: ((NativeUIResult<T>) -> Unit) -> Cancellable,
): T? =
    suspendCancellableCoroutine { continuation ->
        val handle =
            start { result ->
                requestId?.let(requests::remove)
                if (!continuation.isActive) return@start
                when (result) {
                    is NativeUIResult.Success -> continuation.resume(result.value)
                    is NativeUIResult.Failure -> continuation.resumeWithException(result.error.toFlutterError())
                }
            }
        if (requestId != null && continuation.isActive) requests[requestId] = handle
        continuation.invokeOnCancellation { handle.cancel() }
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
