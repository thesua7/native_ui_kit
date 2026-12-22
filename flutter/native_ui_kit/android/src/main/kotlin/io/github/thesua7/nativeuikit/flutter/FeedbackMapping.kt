package io.github.thesua7.nativeuikit.flutter

import io.github.thesua7.nativeuikit.model.Haptic
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.model.LoadingEnd
import io.github.thesua7.nativeuikit.model.LoadingOptions
import io.github.thesua7.nativeuikit.model.ToastPosition
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.model.ToastStyle

/** Converts share / toast / haptic messages to the native core's models. */
internal object FeedbackMapping {
    fun share(message: ShareMessage): ShareRequest =
        ShareRequest(
            text = message.text,
            url = message.url,
            files = message.files,
            mimeType = message.mimeType,
            subject = message.subject,
            anchor = message.anchor?.let(Mapping::rect),
        )

    fun toast(message: ToastMessage): ToastRequest =
        ToastRequest(
            message = message.message,
            style =
                when (message.style) {
                    ToastStyleMessage.INFO -> ToastStyle.INFO
                    ToastStyleMessage.SUCCESS -> ToastStyle.SUCCESS
                    ToastStyleMessage.ERROR -> ToastStyle.ERROR
                },
            long = message.long,
            actionTitle = message.actionTitle,
            position = message.position?.let { ToastPosition.entries[it.ordinal] },
            offset = message.offset.toFloat(),
            queues = message.queues,
        )

    fun loading(message: LoadingOptionsMessage): LoadingOptions = LoadingOptions(message.timeoutMs, message.cancellable)

    fun loadingEnd(end: LoadingEnd): LoadingEndMessage =
        when (end) {
            LoadingEnd.TIMED_OUT -> LoadingEndMessage.TIMED_OUT
            LoadingEnd.CANCELLED -> LoadingEndMessage.CANCELLED
        }

    fun haptic(message: HapticMessage): Haptic =
        when (message) {
            HapticMessage.LIGHT -> Haptic.LIGHT
            HapticMessage.MEDIUM -> Haptic.MEDIUM
            HapticMessage.HEAVY -> Haptic.HEAVY
            HapticMessage.SELECTION -> Haptic.SELECTION
            HapticMessage.SUCCESS -> Haptic.SUCCESS
            HapticMessage.WARNING -> Haptic.WARNING
            HapticMessage.ERROR -> Haptic.ERROR
        }
}
