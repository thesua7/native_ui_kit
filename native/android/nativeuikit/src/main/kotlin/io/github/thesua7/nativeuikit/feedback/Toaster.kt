package io.github.thesua7.nativeuikit.feedback

import android.app.Activity
import android.content.Context
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityManager
import android.widget.FrameLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.google.android.material.color.MaterialColors
import com.google.android.material.snackbar.BaseTransientBottomBar
import com.google.android.material.snackbar.Snackbar
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.ToastPosition
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.model.ToastStyle
import io.github.thesua7.nativeuikit.ui.ThemedContext
import com.google.android.material.R as MaterialR

/**
 * Shows toasts as Material 3 Snackbars. A new toast replaces the visible one unless it asks to
 * queue. The bar stays clear of the system bars, the display cutout and the keyboard.
 */
internal class Toaster {
    private class Queued(
        val activity: Activity,
        val request: ToastRequest,
        val theme: NativeUITheme,
        val done: (Boolean) -> Unit,
    )

    private var current: Snackbar? = null
    private val waiting = ArrayDeque<Queued>()

    fun show(
        activity: Activity,
        request: ToastRequest,
        theme: NativeUITheme,
        done: (Boolean) -> Unit,
    ) {
        if (request.queues && current != null) {
            waiting.addLast(Queued(activity, request, theme, done))
            return
        }
        present(activity, request, theme, done)
    }

    fun dismiss() {
        val dropped = waiting.toList()
        waiting.clear()
        dropped.forEach { it.done(false) }
        current?.dismiss()
        current = null
    }

    private fun present(
        activity: Activity,
        request: ToastRequest,
        theme: NativeUITheme,
        done: (Boolean) -> Unit,
    ) {
        val context = ThemedContext.wrap(activity, theme)
        val root = activity.findViewById<ViewGroup>(android.R.id.content)
        val snackbar = Snackbar.make(context, root, request.message, Snackbar.LENGTH_LONG)
        snackbar.duration = duration(context, request)
        var tapped = false
        request.actionTitle?.let { title -> snackbar.setAction(title) { tapped = true } }
        style(context, snackbar, request.style)
        place(snackbar, request)
        snackbar.addCallback(
            object : BaseTransientBottomBar.BaseCallback<Snackbar>() {
                override fun onDismissed(
                    transientBottomBar: Snackbar,
                    event: Int,
                ) {
                    if (current === transientBottomBar) current = null
                    done(tapped)
                    if (current == null) next()
                }
            },
        )
        current?.dismiss()
        current = snackbar
        snackbar.show()
    }

    private fun next() {
        val queued = waiting.removeFirstOrNull() ?: return
        if (queued.activity.isFinishing || queued.activity.isDestroyed) {
            queued.done(false)
            next()
            return
        }
        present(queued.activity, queued.request, queued.theme, queued.done)
    }

    /**
     * 4 s, or 10 s with an action or `long`. Stretched to the user's "time to take action"
     * setting; with TalkBack on, a toast with an action stays until it is used or dismissed.
     */
    private fun duration(
        context: Context,
        request: ToastRequest,
    ): Int {
        val accessibility = context.getSystemService(AccessibilityManager::class.java)
        var flags = AccessibilityManager.FLAG_CONTENT_TEXT or AccessibilityManager.FLAG_CONTENT_ICONS
        if (request.actionTitle != null) flags = flags or AccessibilityManager.FLAG_CONTENT_CONTROLS
        return when {
            request.actionTitle != null && accessibility?.isTouchExplorationEnabled == true -> Snackbar.LENGTH_INDEFINITE
            accessibility == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.Q -> request.durationMs
            else -> accessibility.getRecommendedTimeoutMillis(request.durationMs, flags)
        }
    }

    /** Colours (WCAG AA tonal pairs) and a leading icon so the style is not told by colour alone. */
    private fun style(
        context: Context,
        snackbar: Snackbar,
        style: ToastStyle,
    ) {
        val (background, foreground, icon) =
            when (style) {
                ToastStyle.INFO ->
                    Triple(
                        MaterialColors.getColor(context, MaterialR.attr.colorSurfaceInverse, 0),
                        MaterialColors.getColor(context, MaterialR.attr.colorOnSurfaceInverse, 0),
                        R.drawable.nativeuikit_ic_info,
                    )
                ToastStyle.SUCCESS ->
                    Triple(
                        ContextCompat.getColor(context, R.color.nativeuikit_success_container),
                        ContextCompat.getColor(context, R.color.nativeuikit_on_success_container),
                        R.drawable.nativeuikit_ic_success,
                    )
                ToastStyle.ERROR ->
                    Triple(
                        MaterialColors.getColor(context, MaterialR.attr.colorErrorContainer, 0),
                        MaterialColors.getColor(context, MaterialR.attr.colorOnErrorContainer, 0),
                        R.drawable.nativeuikit_ic_error,
                    )
            }
        if (style != ToastStyle.INFO) {
            snackbar.setBackgroundTint(background)
            snackbar.setTextColor(foreground)
            snackbar.setActionTextColor(foreground)
        }
        val text = snackbar.view.findViewById<TextView>(MaterialR.id.snackbar_text) ?: return
        val drawable = ContextCompat.getDrawable(context, icon)?.mutate() ?: return
        drawable.setTint(
            if (style ==
                ToastStyle.INFO
            ) {
                MaterialColors.getColor(context, MaterialR.attr.colorPrimaryInverse, foreground)
            } else {
                foreground
            },
        )
        text.setCompoundDrawablesRelativeWithIntrinsicBounds(drawable, null, null, null)
        text.compoundDrawablePadding = (ICON_GAP_DP * context.resources.displayMetrics.density).toInt()
    }

    /** Pins the bar to its edge, above system bars, cutout and keyboard, plus the request's offset. */
    private fun place(
        snackbar: Snackbar,
        request: ToastRequest,
    ) {
        val view = snackbar.view
        val top = request.position == ToastPosition.TOP
        val params = view.layoutParams as? FrameLayout.LayoutParams ?: return
        val base = Margins(params.leftMargin, params.topMargin, params.rightMargin, params.bottomMargin)
        val offset = (request.offset * view.resources.displayMetrics.density).toInt()
        params.gravity = (if (top) Gravity.TOP else Gravity.BOTTOM) or Gravity.CENTER_HORIZONTAL
        view.layoutParams = params
        // We apply every inset ourselves, so Material must not add the gesture inset again.
        snackbar.isGestureInsetBottomIgnored = true
        if (top) snackbar.animationMode = BaseTransientBottomBar.ANIMATION_MODE_FADE
        ViewCompat.setOnApplyWindowInsetsListener(view) { target, insets ->
            val bars =
                insets.getInsets(
                    WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
                )
            val ime = insets.getInsets(WindowInsetsCompat.Type.ime())
            (target.layoutParams as? FrameLayout.LayoutParams)?.let { lp ->
                lp.leftMargin = base.left + bars.left
                lp.rightMargin = base.right + bars.right
                lp.topMargin = base.top + if (top) bars.top + offset else 0
                lp.bottomMargin = base.bottom + if (top) 0 else maxOf(bars.bottom, ime.bottom) + offset
                target.layoutParams = lp
            }
            insets
        }
        ViewCompat.requestApplyInsets(view)
        view.addOnAttachStateChangeListener(
            object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(attached: View) = ViewCompat.requestApplyInsets(attached)

                override fun onViewDetachedFromWindow(detached: View) = Unit
            },
        )
    }

    private data class Margins(
        val left: Int,
        val top: Int,
        val right: Int,
        val bottom: Int,
    )

    private companion object {
        const val ICON_GAP_DP = 12
    }
}
