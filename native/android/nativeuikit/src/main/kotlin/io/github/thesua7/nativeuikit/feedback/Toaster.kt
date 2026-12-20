package io.github.thesua7.nativeuikit.feedback

import android.app.Activity
import android.view.View
import com.google.android.material.color.MaterialColors
import com.google.android.material.snackbar.BaseTransientBottomBar
import com.google.android.material.snackbar.Snackbar
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.model.ToastStyle
import io.github.thesua7.nativeuikit.ui.ThemedContext
import com.google.android.material.R as MaterialR

/** Shows toasts as Material Snackbars. A new toast replaces the visible one. */
internal class Toaster {
    private var current: Snackbar? = null

    fun show(
        activity: Activity,
        request: ToastRequest,
        theme: NativeUITheme,
        done: (Boolean) -> Unit,
    ) {
        val context = ThemedContext.wrap(activity, theme)
        val root = activity.findViewById<View>(android.R.id.content)
        val duration = if (request.long || request.actionTitle != null) Snackbar.LENGTH_LONG else Snackbar.LENGTH_SHORT
        val snackbar = Snackbar.make(context, root, request.message, duration)
        if (request.actionTitle != null) {
            snackbar.duration = ACTION_DURATION_MS
        }
        var tapped = false
        request.actionTitle?.let { title -> snackbar.setAction(title) { tapped = true } }
        if (request.style == ToastStyle.ERROR) {
            snackbar.setBackgroundTint(MaterialColors.getColor(context, MaterialR.attr.colorErrorContainer, 0))
            snackbar.setTextColor(MaterialColors.getColor(context, MaterialR.attr.colorOnErrorContainer, 0))
            snackbar.setActionTextColor(MaterialColors.getColor(context, MaterialR.attr.colorOnErrorContainer, 0))
        }
        snackbar.addCallback(
            object : BaseTransientBottomBar.BaseCallback<Snackbar>() {
                override fun onDismissed(
                    transientBottomBar: Snackbar,
                    event: Int,
                ) {
                    if (current === transientBottomBar) current = null
                    done(tapped)
                }
            },
        )
        current?.dismiss()
        current = snackbar
        snackbar.show()
    }

    fun dismiss() {
        current?.dismiss()
        current = null
    }

    private companion object {
        const val ACTION_DURATION_MS = 6000
    }
}
