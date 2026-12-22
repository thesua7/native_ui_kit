package io.github.thesua7.nativeuikit.feedback

import android.app.Activity
import android.app.Application
import android.app.Dialog
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.LayoutInflater
import android.widget.TextView
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.LoadingEnd
import io.github.thesua7.nativeuikit.model.LoadingOptions
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.ui.NoLifecycleCallbacks
import io.github.thesua7.nativeuikit.ui.ThemedContext
import java.lang.ref.WeakReference

/**
 * A blocking progress dialog.
 *
 * - Touches are blocked at once, but it only appears after a short grace time, so fast work
 *   never flashes it; once visible it stays a minimum time.
 * - Calling `show` again updates the text in place.
 * - It hides on its own after the timeout, and optionally offers Cancel (and back).
 * - While a modal is up it steps aside, and comes back when the modal closes.
 * - It is shown again after the activity is recreated, and never leaks the old window.
 */
internal class LoadingHud(
    private val clock: () -> Long = SystemClock::uptimeMillis,
) {
    private class State(
        var message: String?,
        var theme: NativeUITheme,
        var options: LoadingOptions,
        var onEnd: ((LoadingEnd) -> Unit)?,
    )

    private val main = Handler(Looper.getMainLooper())
    private var state: State? = null
    private var dialog: Dialog? = null
    private var host = WeakReference<Activity>(null)
    private var watcher: Application.ActivityLifecycleCallbacks? = null
    private var visibleSince = NOT_VISIBLE
    private var suspended = false
    private var dialogCancellable = false
    private val reveal = Runnable { revealNow() }
    private val timeout = Runnable { end(LoadingEnd.TIMED_OUT) }
    private val delayedClose = Runnable { closeDialog() }

    val isShowing: Boolean get() = state != null

    fun show(
        activity: Activity,
        message: String?,
        theme: NativeUITheme,
        options: LoadingOptions = LoadingOptions(),
        onEnd: ((LoadingEnd) -> Unit)? = null,
    ) {
        main.removeCallbacks(delayedClose)
        val current = state
        state = State(message, theme, options, onEnd)
        restartTimeout(options)
        val shown = dialog
        if (shown != null && host.get() === activity && dialogCancellable == options.cancellable) {
            updateText(shown, message, announce = current?.message != message)
            return
        }
        val wasVisible = visibleSince != NOT_VISIBLE
        closeDialog()
        open(activity, revealAt = if (wasVisible) 0 else GRACE_MS)
    }

    /** Hides it, after the minimum display time if it is visible. */
    fun hide() {
        main.removeCallbacks(reveal)
        main.removeCallbacks(timeout)
        state = null
        if (visibleSince == NOT_VISIBLE) {
            closeDialog()
            return
        }
        val remaining = MIN_VISIBLE_MS - (clock() - visibleSince)
        if (remaining > 0) main.postDelayed(delayedClose, remaining) else closeDialog()
    }

    /** Steps aside while a modal is visible, and comes back afterwards. */
    fun setSuspended(value: Boolean) {
        if (suspended == value) return
        suspended = value
        val shown = dialog ?: return
        if (value) {
            shown.hide()
        } else if (visibleSince != NOT_VISIBLE) {
            shown.show()
        }
    }

    /** Re-shows the HUD on a recreated activity. */
    fun rebind(activity: Activity) {
        if (state == null) return
        val wasVisible = visibleSince != NOT_VISIBLE
        closeDialog()
        open(activity, revealAt = if (wasVisible) 0 else GRACE_MS)
    }

    private fun open(
        activity: Activity,
        revealAt: Long,
    ) {
        val current = state ?: return
        val context = ThemedContext.wrap(activity, current.theme)
        val view = LayoutInflater.from(context).inflate(R.layout.nativeuikit_hud, null, false)
        val builder =
            MaterialAlertDialogBuilder(context)
                .setView(view)
                .setCancelable(current.options.cancellable)
        if (current.options.cancellable) {
            builder.setNegativeButton(R.string.nativeuikit_cancel) { _, _ -> end(LoadingEnd.CANCELLED) }
        }
        val created = builder.create()
        created.setCanceledOnTouchOutside(false)
        // Back (predictive back included) only closes a cancellable HUD.
        created.setOnCancelListener { end(LoadingEnd.CANCELLED) }
        updateText(created, current.message, announce = false, view = view)
        dialog = created
        dialogCancellable = current.options.cancellable
        host = WeakReference(activity)
        watch(activity)
        created.show()
        // Invisible until the grace time is over; touches are blocked already.
        created.window?.setDimAmount(0f)
        created.window?.decorView?.alpha = 0f
        if (suspended) created.hide()
        if (revealAt <= 0) revealNow() else main.postDelayed(reveal, revealAt)
    }

    private fun revealNow() {
        val shown = dialog ?: return
        visibleSince = clock()
        shown.window?.setDimAmount(DIM)
        shown.window
            ?.decorView
            ?.animate()
            ?.alpha(1f)
            ?.setDuration(FADE_MS)
            ?.start()
        shown.findViewById<TextView>(R.id.nativeuikit_hud_message)?.let { it.announceForAccessibility(it.text) }
    }

    private fun updateText(
        target: Dialog,
        message: String?,
        announce: Boolean,
        view: android.view.View? = null,
    ) {
        val text = (view ?: target.window?.decorView)?.findViewById<TextView>(R.id.nativeuikit_hud_message) ?: return
        text.text = message ?: text.context.getString(R.string.nativeuikit_loading)
        if (announce && visibleSince != NOT_VISIBLE) text.announceForAccessibility(text.text)
    }

    private fun restartTimeout(options: LoadingOptions) {
        main.removeCallbacks(timeout)
        options.timeoutMs?.let { main.postDelayed(timeout, it) }
    }

    private fun end(reason: LoadingEnd) {
        val onEnd = state?.onEnd
        main.removeCallbacks(reveal)
        main.removeCallbacks(timeout)
        state = null
        closeDialog()
        onEnd?.invoke(reason)
    }

    /** Closes the dialog before its activity is destroyed, so its window never leaks. */
    private fun watch(activity: Activity) {
        unwatch()
        val callbacks =
            object : Application.ActivityLifecycleCallbacks by NoLifecycleCallbacks {
                override fun onActivityDestroyed(destroyed: Activity) {
                    if (destroyed !== activity) return
                    val keep = visibleSince
                    closeDialog()
                    if (activity.isChangingConfigurations) {
                        // Shown again by rebind on the new activity, visible at once if it was.
                        visibleSince = keep
                    } else {
                        main.removeCallbacks(timeout)
                        state = null
                    }
                }
            }
        activity.application.registerActivityLifecycleCallbacks(callbacks)
        watcher = callbacks
    }

    private fun unwatch() {
        val callbacks = watcher ?: return
        watcher = null
        host.get()?.application?.unregisterActivityLifecycleCallbacks(callbacks)
    }

    private fun closeDialog() {
        main.removeCallbacks(delayedClose)
        main.removeCallbacks(reveal)
        val shown = dialog
        dialog = null
        unwatch()
        visibleSince = NOT_VISIBLE
        // The window may already be gone with its activity.
        runCatching { shown?.dismiss() }
    }

    internal companion object {
        const val GRACE_MS = 300L
        const val MIN_VISIBLE_MS = 500L
        const val FADE_MS = 150L
        const val DIM = 0.32f
        const val NOT_VISIBLE = -1L
    }
}
