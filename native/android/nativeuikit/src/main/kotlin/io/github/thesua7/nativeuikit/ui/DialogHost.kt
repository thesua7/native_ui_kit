package io.github.thesua7.nativeuikit.ui

import android.app.Activity
import android.os.Bundle
import androidx.core.os.BundleCompat
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentActivity
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.NativeUITheme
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
        pending[key] = Pending(onResult, ::listen)
        listen(activity, key)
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
        pending[key] = Pending(onResult, attach)
        attach(activity, key)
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
        pending.remove(key)
        val manager = (activities.currentActivity() as? FragmentActivity)?.supportFragmentManager ?: return
        manager.clearFragmentResultListener(key)
        manager.clearFragmentResult(key)
        (manager.findFragmentByTag(key) as? DialogFragment)?.dismissAllowingStateLoss()
    }

    /** Reconnects pending dialogs after [activity] was recreated; closes dialogs nobody waits for. */
    public fun rebind(activity: FragmentActivity) {
        pending.forEach { (key, entry) -> entry.attach(activity, key) }
        activity.supportFragmentManager.fragments
            .filter { it.tag?.startsWith(KEY_PREFIX) == true && it.tag !in pending }
            .forEach { (it as? DialogFragment)?.dismissAllowingStateLoss() }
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
        val deliver = { result: Bundle? ->
            if (!done) {
                done = true
                onResult(result)
            }
        }
        val context = ThemedContext.wrap(activity, theme)
        val dialog = DialogContents.forKind(kind).create(context, request, theme.tintColor) { deliver(it) }
        dialog.setOnCancelListener { deliver(null) }
        dialog.show()
        return Dismissible {
            done = true
            dialog.dismiss()
        }
    }

    private fun newKey(): String = KEY_PREFIX + UUID.randomUUID()

    private companion object {
        const val KEY_PREFIX = "nativeuikit:"
    }
}
