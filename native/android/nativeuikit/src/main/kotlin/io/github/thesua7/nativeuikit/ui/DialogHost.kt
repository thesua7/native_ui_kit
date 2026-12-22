package io.github.thesua7.nativeuikit.ui

import android.app.Activity
import android.app.Application
import android.os.Bundle
import androidx.core.os.BundleCompat
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.NativeUITheme
import java.lang.ref.WeakReference
import java.util.UUID

/**
 * Shows dialogs and routes their results back. In a [FragmentActivity] dialogs are fragments,
 * so they survive rotation; [rebind] reconnects pending results to the recreated activity.
 * In any other activity a plain dialog is shown.
 */
public class DialogHost internal constructor(
    private val activities: ActivityProvider,
) {
    private class Pending(
        val onResult: (Bundle?) -> Unit,
        val attach: (FragmentActivity, String) -> Unit,
        /** The activity showing the UI, so it can still be closed after the provider detached. */
        var host: WeakReference<FragmentActivity>,
    )

    private val pending = linkedMapOf<String, Pending>()

    internal fun show(
        activity: Activity,
        kind: String,
        request: Bundle,
        theme: NativeUITheme,
        onResult: (Bundle?) -> Unit,
    ): Dismissible {
        if (activity !is FragmentActivity) return showPlain(activity, kind, request, theme, onResult)
        val key = newKey()
        pending[key] = Pending(onResult, ::listen, WeakReference(activity))
        listen(activity, key)
        watchFinish(activity)
        NativeDialogFragment.newInstance(kind, request, theme).show(activity.supportFragmentManager, key)
        return Dismissible { close(key) }
    }

    /** Registers a fragment-based UI that manages its own listeners (e.g. Material pickers). */
    internal fun track(
        activity: FragmentActivity,
        attach: (FragmentActivity, String) -> Unit,
        onResult: (Bundle?) -> Unit,
    ): String {
        val key = newKey()
        pending[key] = Pending(onResult, attach, WeakReference(activity))
        attach(activity, key)
        watchFinish(activity)
        return key
    }

    /** Delivers the result for [key] once and forgets it. */
    internal fun complete(
        key: String,
        result: Bundle?,
    ) {
        pending.remove(key)?.onResult?.invoke(result)
    }

    /** Closes the UI for [key] without delivering a result. */
    internal fun close(key: String) {
        val host = pending.remove(key)?.host?.get()
        val manager = ((activities.currentActivity() as? FragmentActivity) ?: host)?.supportFragmentManager ?: return
        manager.clearFragmentResultListener(key)
        manager.clearFragmentResult(key)
        (manager.findFragmentByTag(key) as? DialogFragment)?.dismissAllowingStateLoss()
    }

    /** Reconnects pending dialogs after [activity] was recreated; closes dialogs nobody waits for. */
    public fun rebind(activity: FragmentActivity) {
        pending.forEach { (key, entry) ->
            entry.host = WeakReference(activity)
            entry.attach(activity, key)
        }
        activity.supportFragmentManager.fragments
            .filter { it.tag?.startsWith(KEY_PREFIX) == true && it.tag !in pending }
            .forEach { (it as? DialogFragment)?.dismissAllowingStateLoss() }
    }

    private val watched = java.util.WeakHashMap<FragmentActivity, Unit>()

    /**
     * When [activity] is destroyed for good (not a configuration change), its dialogs are gone and
     * no recreated activity will rebind them: complete them with `null` so callers and the queue
     * never wait forever.
     */
    private fun watchFinish(activity: FragmentActivity) {
        if (watched.put(activity, Unit) != null) return
        activity.lifecycle.addObserver(
            object : DefaultLifecycleObserver {
                override fun onDestroy(owner: LifecycleOwner) {
                    watched.remove(activity)
                    if (activity.isChangingConfigurations) return
                    pending
                        .filterValues { it.host.get() === activity }
                        .keys
                        .toList()
                        .forEach { complete(it, null) }
                }
            },
        )
    }

    private fun listen(
        activity: FragmentActivity,
        key: String,
    ) {
        activity.supportFragmentManager.setFragmentResultListener(key, activity) { resultKey, bundle ->
            complete(resultKey, BundleCompat.getParcelable(bundle, NativeDialogFragment.RESULT_VALUE, Bundle::class.java))
        }
    }

    private fun showPlain(
        activity: Activity,
        kind: String,
        request: Bundle,
        theme: NativeUITheme,
        onResult: (Bundle?) -> Unit,
    ): Dismissible {
        var done = false
        val application = activity.application
        var watcher: Application.ActivityLifecycleCallbacks? = null
        val deliver = { result: Bundle? ->
            if (!done) {
                done = true
                watcher?.let(application::unregisterActivityLifecycleCallbacks)
                onResult(result)
            }
        }
        val context = ThemedContext.wrap(activity, theme)
        var shown: android.app.Dialog? = null
        // Contents with their own button handling (text input) do not dismiss themselves.
        val dialog =
            DialogContents.forKind(kind).create(context, request, theme.tintColor) {
                deliver(it)
                shown?.dismiss()
            }
        shown = dialog
        dialog.setOnCancelListener { deliver(null) }
        dialog.setOnDismissListener { deliver(null) }
        // A plain dialog does not survive its activity (rotation included): when the activity is
        // destroyed the window goes away without any dialog callback, so complete with null here.
        val onDestroyed =
            object : Application.ActivityLifecycleCallbacks by NoLifecycleCallbacks {
                override fun onActivityDestroyed(destroyed: Activity) {
                    if (destroyed !== activity) return
                    deliver(null)
                    dialog.dismiss()
                }
            }
        watcher = onDestroyed
        application.registerActivityLifecycleCallbacks(onDestroyed)
        dialog.show()
        return Dismissible {
            done = true
            application.unregisterActivityLifecycleCallbacks(onDestroyed)
            dialog.dismiss()
        }
    }

    private fun newKey(): String = KEY_PREFIX + UUID.randomUUID()

    private companion object {
        const val KEY_PREFIX = "nativeuikit:"
    }
}

/** Empty lifecycle callbacks to delegate to, so a watcher overrides only what it needs. */
internal object NoLifecycleCallbacks : Application.ActivityLifecycleCallbacks {
    override fun onActivityCreated(
        activity: Activity,
        savedInstanceState: Bundle?,
    ): Unit = Unit

    override fun onActivityStarted(activity: Activity): Unit = Unit

    override fun onActivityResumed(activity: Activity): Unit = Unit

    override fun onActivityPaused(activity: Activity): Unit = Unit

    override fun onActivityStopped(activity: Activity): Unit = Unit

    override fun onActivitySaveInstanceState(
        activity: Activity,
        outState: Bundle,
    ): Unit = Unit

    override fun onActivityDestroyed(activity: Activity): Unit = Unit
}
