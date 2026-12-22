package io.github.thesua7.nativeuikit.presenters

import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.Menu
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.PopupMenu
import com.google.android.material.color.MaterialColors
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.ui.Icons
import io.github.thesua7.nativeuikit.ui.ThemedContext
import kotlin.math.roundToInt

/**
 * Shows a Material 3 `PopupMenu` anchored to the request's rectangle. A transparent anchor
 * view is placed over the rectangle and removed when the menu closes.
 */
public class ContextMenuPresenter : ModalPresenter<ContextMenuRequest, Int> {
    override fun present(
        scope: PresentationScope,
        request: ContextMenuRequest,
        done: (Int?) -> Unit,
    ): Dismissible {
        val content =
            scope.activity.findViewById<ViewGroup>(android.R.id.content)
                ?: throw NativeUIException(NativeUIException.Code.NO_PRESENTER, "The activity has no content view.")
        val anchor = placeAnchor(content, request)
        val context = ThemedContext.wrap(scope.activity, scope.theme)
        val popup = PopupMenu(context, anchor, Gravity.NO_GRAVITY)
        val error = MaterialColors.getColor(context, androidx.appcompat.R.attr.colorError, 0)
        request.items.forEachIndexed { index, item ->
            val title =
                SpannableString(item.title).apply {
                    if (item.isDestructive) setSpan(ForegroundColorSpan(error), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                }
            val menuItem = popup.menu.add(Menu.NONE, index, index, title)
            Icons.drawable(context, item.icon)?.let { menuItem.icon = it }
        }
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) popup.setForceShowIcon(true)
        var chosen: Int? = null
        var dismissedByLibrary = false
        popup.setOnMenuItemClickListener {
            chosen = it.itemId
            true
        }
        val application = scope.activity.application
        val host = scope.activity
        // A popup window does not survive its activity (rotation included) and reports nothing when
        // it goes away with it: close it while the activity is being destroyed, so it completes.
        val onDestroyed =
            object : android.app.Application.ActivityLifecycleCallbacks by io.github.thesua7.nativeuikit.ui.NoLifecycleCallbacks {
                override fun onActivityDestroyed(activity: android.app.Activity) {
                    if (activity === host) popup.dismiss()
                }
            }
        application.registerActivityLifecycleCallbacks(onDestroyed)
        popup.setOnDismissListener {
            application.unregisterActivityLifecycleCallbacks(onDestroyed)
            content.removeView(anchor)
            if (!dismissedByLibrary) done(chosen)
        }
        popup.show()
        return Dismissible {
            dismissedByLibrary = true
            popup.dismiss()
        }
    }

    private fun placeAnchor(
        content: ViewGroup,
        request: ContextMenuRequest,
    ): View {
        val density = content.resources.displayMetrics.density
        val origin = IntArray(2).also(content::getLocationInWindow)
        val rect = request.anchor
        val anchor = View(content.context).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO }
        val params =
            FrameLayout.LayoutParams(
                (rect.width * density).roundToInt().coerceAtLeast(1),
                (rect.height * density).roundToInt().coerceAtLeast(1),
            )
        params.leftMargin = (rect.x * density).roundToInt() - origin[0]
        params.topMargin = (rect.y * density).roundToInt() - origin[1]
        content.addView(anchor, params)
        return anchor
    }
}
