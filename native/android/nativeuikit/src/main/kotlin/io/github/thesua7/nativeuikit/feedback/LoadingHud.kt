package io.github.thesua7.nativeuikit.feedback

import android.app.Activity
import android.app.Dialog
import android.view.LayoutInflater
import android.widget.TextView
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.ui.ThemedContext

/** A blocking progress dialog. It is shown again after the activity is recreated. */
internal class LoadingHud {
    private var dialog: Dialog? = null
    private var shown: Pair<String?, NativeUITheme>? = null

    val isShowing: Boolean get() = shown != null

    fun show(
        activity: Activity,
        message: String?,
        theme: NativeUITheme,
    ) {
        shown = message to theme
        dialog?.dismiss()
        val context = ThemedContext.wrap(activity, theme)
        val view = LayoutInflater.from(context).inflate(R.layout.nativeuikit_hud, null, false)
        val text = message ?: context.getString(R.string.nativeuikit_loading)
        view.findViewById<TextView>(R.id.nativeuikit_hud_message).text = text
        dialog =
            com.google.android.material.dialog
                .MaterialAlertDialogBuilder(context)
                .setView(view)
                .setCancelable(false)
                .create()
                .also {
                    it.setCanceledOnTouchOutside(false)
                    it.show()
                    view.announceForAccessibility(text)
                }
    }

    fun hide() {
        shown = null
        dialog?.dismiss()
        dialog = null
    }

    /** Re-shows the HUD on a recreated activity. */
    fun rebind(activity: Activity) {
        val (message, theme) = shown ?: return
        dialog = null
        show(activity, message, theme)
    }
}
