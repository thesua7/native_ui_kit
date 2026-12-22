package io.github.thesua7.nativeuikit.presenters

import android.app.Activity
import android.app.Application
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import androidx.core.content.ContextCompat
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.ui.ShareIntents
import java.util.UUID

/**
 * Shows the system share sheet (`Intent.createChooser`). Completes with the package name of the chosen
 * app, or `null` when the sheet is dismissed (or when the system does not report the choice).
 */
public class SharePresenter : ModalPresenter<ShareRequest, String> {
    override fun present(
        scope: PresentationScope,
        request: ShareRequest,
        done: (String?) -> Unit,
    ): Dismissible {
        val activity = scope.activity
        ShareIntents.clearCopies(activity)
        val session = ShareSession(activity, done)
        val chooser = Intent.createChooser(ShareIntents.build(activity, request), request.subject, session.sender())
        session.start()
        activity.startActivity(chooser)
        return Dismissible { session.finish() }
    }
}

/** Listens for the chosen target and for the host activity coming back, then completes once. */
private class ShareSession(
    private val activity: Activity,
    private val done: (String?) -> Unit,
) : Application.ActivityLifecycleCallbacks {
    private val action = "${activity.packageName}.nativeuikit.SHARE_CHOSEN.${UUID.randomUUID()}"
    private val app = activity.application
    private var chosen: String? = null
    private var paused = false
    private var finished = false

    private val receiver =
        object : BroadcastReceiver() {
            override fun onReceive(
                context: Context,
                intent: Intent,
            ) {
                chosen = chosenPackage(intent)
            }
        }

    fun sender() =
        PendingIntent
            .getBroadcast(
                activity,
                0,
                Intent(action).setPackage(activity.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
            ).intentSender

    fun start() {
        ContextCompat.registerReceiver(app, receiver, IntentFilter(action), ContextCompat.RECEIVER_NOT_EXPORTED)
        app.registerActivityLifecycleCallbacks(this)
    }

    fun finish() {
        main.removeCallbacksAndMessages(null)
        if (finished) return
        finished = true
        app.unregisterActivityLifecycleCallbacks(this)
        app.unregisterReceiver(receiver)
        done(chosen)
    }

    override fun onActivityPaused(activity: Activity) {
        if (activity.javaClass == this.activity.javaClass) paused = true
    }

    override fun onActivityResumed(activity: Activity) {
        // The chosen-target broadcast can arrive just after the host resumes: give it a moment,
        // so a share is not reported as dismissed.
        if (paused && activity.javaClass == this.activity.javaClass) main.postDelayed(::finish, RESULT_GRACE_MS)
    }

    private val main = android.os.Handler(android.os.Looper.getMainLooper())

    override fun onActivityCreated(
        activity: Activity,
        savedInstanceState: Bundle?,
    ) = Unit

    override fun onActivityStarted(activity: Activity) = Unit

    override fun onActivityStopped(activity: Activity) = Unit

    override fun onActivitySaveInstanceState(
        activity: Activity,
        outState: Bundle,
    ) = Unit

    override fun onActivityDestroyed(activity: Activity) = Unit

    private companion object {
        const val RESULT_GRACE_MS = 500L
    }

    private fun chosenPackage(intent: Intent): String? {
        val component =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT)
            }
        return component?.packageName
    }
}
