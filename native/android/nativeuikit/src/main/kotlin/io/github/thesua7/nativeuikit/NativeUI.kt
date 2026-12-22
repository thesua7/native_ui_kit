package io.github.thesua7.nativeuikit

import android.os.Handler
import android.os.Looper
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import io.github.thesua7.nativeuikit.core.Cancellable
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.core.ModalQueue
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.core.OnceCallback
import io.github.thesua7.nativeuikit.core.PresentationPolicy
import io.github.thesua7.nativeuikit.core.ResultCallback
import io.github.thesua7.nativeuikit.feedback.Haptics
import io.github.thesua7.nativeuikit.feedback.LoadingHud
import io.github.thesua7.nativeuikit.feedback.ReviewRequester
import io.github.thesua7.nativeuikit.feedback.Toaster
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.CalendarDate
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.model.DatePickerRequest
import io.github.thesua7.nativeuikit.model.DateRange
import io.github.thesua7.nativeuikit.model.DateRangePickerRequest
import io.github.thesua7.nativeuikit.model.Haptic
import io.github.thesua7.nativeuikit.model.LoadingEnd
import io.github.thesua7.nativeuikit.model.LoadingOptions
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TimeOfDay
import io.github.thesua7.nativeuikit.model.TimePickerRequest
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.presenters.ModalPresenter
import io.github.thesua7.nativeuikit.presenters.PresentationScope
import io.github.thesua7.nativeuikit.presenters.Presenters
import io.github.thesua7.nativeuikit.ui.ActivityProvider
import io.github.thesua7.nativeuikit.ui.DialogHost

/**
 * Entry point for native UI. Create one per activity host; instances share no state.
 * Every method may be called from any thread; callbacks run on the main thread exactly once.
 *
 * ```kotlin
 * val ui = NativeUI(WeakActivityProvider().apply { attach(activity) })
 * ui.alert(AlertRequest("Delete?", actions = listOf(DialogAction("Cancel", ActionStyle.CANCEL)))) { result ->
 *     if (result is NativeUIResult.Success) println(result.value)
 * }
 * ```
 */
public class NativeUI(
    private val activities: ActivityProvider,
    /** Default theme for every call; per-call themes are merged on top. */
    @Volatile public var theme: NativeUITheme = NativeUITheme(),
    /** What happens when a modal is requested while another is visible. */
    @Volatile public var policy: PresentationPolicy = PresentationPolicy.QUEUE,
    private val presenters: Presenters = Presenters(),
) {
    private val main = Handler(Looper.getMainLooper())
    private val queue = ModalQueue()
    private val toaster = Toaster()
    private val hud = LoadingHud()

    /** Shows fragment dialogs; exposed for custom presenters. */
    public val dialogs: DialogHost = DialogHost(activities)

    /** Shows an alert. The result is the tapped action's index, or `null` for cancel. */
    public fun alert(
        request: AlertRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<Int>,
    ): Cancellable = presentModal(presenters.alert, request, request::validate, theme, callback)

    /** Shows an action sheet. The result is the chosen item's index, or `null` for cancel. */
    public fun actionSheet(
        request: ActionSheetRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<Int>,
    ): Cancellable = presentModal(presenters.actionSheet, request, request::validate, theme, callback)

    /** Shows a text input dialog. The result is the entered text, or `null` for cancel. */
    public fun textInput(
        request: TextInputRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<String>,
    ): Cancellable = presentModal(presenters.textInput, request, request::validate, theme, callback)

    /** Shows a menu anchored to a rectangle. The result is the chosen index, or `null`. */
    public fun contextMenu(
        request: ContextMenuRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<Int>,
    ): Cancellable = presentModal(presenters.contextMenu, request, request::validate, theme, callback)

    /** Shows a Material date picker. The result is the chosen day, or `null` for cancel. */
    public fun datePicker(
        request: DatePickerRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<CalendarDate>,
    ): Cancellable = presentModal(presenters.datePicker, request, request::validate, theme, callback)

    /** Shows a Material time picker. The result is the chosen time, or `null` for cancel. */
    public fun timePicker(
        request: TimePickerRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<TimeOfDay>,
    ): Cancellable = presentModal(presenters.timePicker, request, request::validate, theme, callback)

    /** Shows a Material date range picker. The result is the chosen range, or `null` for cancel. */
    public fun dateRangePicker(
        request: DateRangePickerRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<DateRange>,
    ): Cancellable = presentModal(presenters.dateRangePicker, request, request::validate, theme, callback)

    /**
     * Reconnects pending dialogs (fragment hosts) and the loading HUD after the host activity was
     * recreated (e.g. rotation). Call it for any activity type.
     */
    public fun onActivityRecreated(activity: android.app.Activity): Unit =
        onMain {
            (activity as? FragmentActivity)?.let(dialogs::rebind)
            hud.rebind(activity)
        }

    /** Shows the system share sheet. The result is the chosen app's package name, or `null` when dismissed. */
    public fun share(
        request: ShareRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<String>,
    ): Cancellable = presentModal(presenters.share, request, request::validate, theme, callback)

    /** Shows a Snackbar. The result is `true` if its action was tapped. A new toast replaces the visible one. */
    public fun toast(
        request: ToastRequest,
        theme: NativeUITheme? = null,
        callback: ResultCallback<Boolean>,
    ): Unit =
        runNow(callback, request::validate) { activity, done ->
            toaster.show(activity, request, this.theme.merged(theme)) { done(it) }
        }

    /**
     * Shows a blocking progress dialog until [hideLoading]. Calling it again updates the message.
     * It appears after a 300 ms grace time, stays at least 500 ms, and closes on its own after
     * [LoadingOptions.timeoutMs]; [onEnd] reports a timeout or a cancel by the user.
     */
    public fun showLoading(
        message: String? = null,
        theme: NativeUITheme? = null,
        options: LoadingOptions = LoadingOptions(),
        onEnd: ((LoadingEnd) -> Unit)? = null,
        callback: ResultCallback<Unit>,
    ): Unit =
        runNow(callback, options::validate) { activity, done ->
            hud.show(activity, message, this.theme.merged(theme), options, onEnd)
            hud.setSuspended(queue.isBusy)
            done(Unit)
        }

    /** Hides the progress dialog, if any. */
    public fun hideLoading(): Unit = onMain { hud.hide() }

    /** Plays haptic feedback, following the user's system setting. Does nothing without a visible activity. */
    public fun haptic(haptic: Haptic): Unit =
        onMain {
            activities
                .currentActivity()
                ?.window
                ?.decorView
                ?.let { Haptics.perform(it, haptic) }
        }

    /** Asks Google Play for the in-app review flow. The result is `false` when the flow is unavailable. */
    public fun requestReview(callback: ResultCallback<Boolean>): Unit =
        runNow(callback, {}) { activity, done -> ReviewRequester.request(activity) { done(it) } }

    /** Closes visible UI (modals, toast, progress) and drops queued requests; pending modals complete with `null`. */
    public fun cancelAll(): Unit =
        onMain {
            queue.cancelAll()
            toaster.dismiss()
            hud.hide()
            hud.setSuspended(false)
        }

    /** Runs a non-modal action on the foreground activity with validation and an exactly-once callback. */
    private fun <Result> runNow(
        callback: ResultCallback<Result>,
        validate: () -> Unit,
        body: (android.app.Activity, (Result?) -> Unit) -> Unit,
    ) = onMain {
        val done = OnceCallback<NativeUIResult<Result>> { callback.onResult(it) }
        try {
            validate()
            body(foregroundActivity()) { done(NativeUIResult.Success(it)) }
        } catch (error: NativeUIException) {
            done(NativeUIResult.Failure(error))
        }
    }

    internal fun <Request, Result> presentModal(
        presenter: ModalPresenter<Request, Result>,
        request: Request,
        validate: () -> Unit,
        themeOverride: NativeUITheme?,
        callback: ResultCallback<Result>,
    ): Cancellable {
        val ticket = CancelTicket()
        onMain {
            val done = OnceCallback<NativeUIResult<Result>> { callback.onResult(it) }
            val resolved = theme.merged(themeOverride)
            try {
                validate()
                ticket.attach(
                    queue.submit(policy, start = { finish ->
                        startModal(presenter, request, resolved, done, finish)
                    }, cancel = { done(NativeUIResult.Success(null)) }),
                )
            } catch (error: NativeUIException) {
                done(NativeUIResult.Failure(error))
            }
        }
        return ticket
    }

    /** A handle returned before the request reached the main thread; [cancel] may come first. */
    private inner class CancelTicket : Cancellable {
        private var inner: Cancellable? = null
        private var cancelled = false

        fun attach(handle: Cancellable) {
            inner = handle
            if (cancelled) handle.cancel()
        }

        override fun cancel() =
            onMain {
                cancelled = true
                inner?.cancel()
                hud.setSuspended(queue.isBusy)
            }
    }

    private fun <Request, Result> startModal(
        presenter: ModalPresenter<Request, Result>,
        request: Request,
        theme: NativeUITheme,
        done: OnceCallback<NativeUIResult<Result>>,
        finish: () -> Unit,
    ): Dismissible? =
        try {
            val scope = PresentationScope(foregroundActivity(), dialogs, theme)
            // The HUD steps aside while a modal is up, and comes back when the queue is idle.
            hud.setSuspended(true)
            presenter.present(scope, request) { value ->
                done(NativeUIResult.Success(value))
                main.post {
                    finish()
                    hud.setSuspended(queue.isBusy)
                }
            }
        } catch (error: NativeUIException) {
            done(NativeUIResult.Failure(error))
            main.post { hud.setSuspended(queue.isBusy) }
            null
        }

    /** The activity to present from, after the background check. */
    internal fun foregroundActivity(): android.app.Activity {
        val activity =
            activities.currentActivity()
                ?: throw NativeUIException(NativeUIException.Code.NO_PRESENTER, "No activity is attached.")
        val started = (activity as? LifecycleOwner)?.lifecycle?.currentState?.isAtLeast(Lifecycle.State.STARTED) ?: true
        val stateSaved = (activity as? FragmentActivity)?.supportFragmentManager?.isStateSaved ?: false
        if (!started || stateSaved) {
            throw NativeUIException(NativeUIException.Code.APP_IN_BACKGROUND, "The app is in the background.")
        }
        return activity
    }

    internal fun onMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else main.post(block)
    }
}
