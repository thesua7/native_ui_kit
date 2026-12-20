package io.github.thesua7.nativeuikit.presenters

import android.app.Activity
import android.os.Bundle
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentActivity
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.ui.ThemedContext

/**
 * Shows a library-owned DialogFragment (e.g. a Material picker) whose listeners are attached in
 * [bind]. After rotation [bind] runs again on the restored fragment, so the result still arrives.
 */
internal inline fun <reified F : DialogFragment> PresentationScope.showTracked(
    crossinline build: () -> F,
    crossinline bind: (F, complete: (Bundle?) -> Unit) -> Unit,
    noinline onResult: (Bundle?) -> Unit,
): Dismissible {
    val activity = activity.requireFragmentActivity()
    val host = dialogs
    var created: F? = null
    val key =
        host.track(activity, attach = { current, key ->
            val fragment = created ?: current.supportFragmentManager.findFragmentByTag(key) as? F
            fragment?.let { bind(it) { result -> host.complete(key, result) } }
        }, onResult = onResult)
    val fragment = build()
    created = fragment
    bind(fragment) { result -> host.complete(key, result) }
    created = null
    fragment.show(activity.supportFragmentManager, key)
    return Dismissible { host.close(key) }
}

internal fun Activity.requireFragmentActivity(): FragmentActivity =
    this as? FragmentActivity ?: throw NativeUIException(
        NativeUIException.Code.UNSUPPORTED,
        "Material pickers need a FragmentActivity host (in Flutter: FlutterFragmentActivity).",
    )

/** Picker theme: the host's own when it is Material 3, otherwise the library's complete M3 theme. */
internal object PickerThemes {
    fun calendar(
        activity: Activity,
        fullscreen: Boolean,
    ): Int =
        when {
            ThemedContext.isMaterial3(activity) -> 0
            fullscreen -> R.style.Theme_NativeUIKit_Calendar_Fullscreen
            else -> R.style.Theme_NativeUIKit_Calendar
        }

    fun time(activity: Activity): Int = if (ThemedContext.isMaterial3(activity)) 0 else R.style.Theme_NativeUIKit_TimePicker
}
