package io.github.thesua7.nativeuikit.presenters

import android.app.Dialog
import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.os.bundleOf
import androidx.core.view.AccessibilityDelegateCompat
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.color.MaterialColors
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.ui.DialogContent
import io.github.thesua7.nativeuikit.ui.Icons

/** Builds a Material 3 bottom sheet with one row per item plus a cancel row. */
internal object ActionSheetContent : DialogContent {
    const val KIND = "actionSheet"
    private const val TITLE = "title"
    private const val MESSAGE = "message"
    private const val ITEMS = "items"
    private const val ICONS = "icons"
    private const val DESTRUCTIVE = "destructive"
    private const val CANCEL = "cancel"
    private const val INDEX = "index"

    fun toBundle(request: ActionSheetRequest): Bundle =
        bundleOf(
            TITLE to request.title,
            MESSAGE to request.message,
            ITEMS to ArrayList(request.items.map { it.title }),
            ICONS to ArrayList(request.items.map { it.icon.orEmpty() }),
            DESTRUCTIVE to request.items.map { it.isDestructive }.toBooleanArray(),
            CANCEL to request.cancelTitle,
        )

    fun resultOf(bundle: Bundle?): Int? = bundle?.getInt(INDEX)

    override fun create(
        context: Context,
        request: Bundle,
        tint: Int?,
        deliver: (Bundle?) -> Unit,
    ): Dialog {
        val dialog = BottomSheetDialog(context)
        val root = LayoutInflater.from(context).inflate(R.layout.nativeuikit_action_sheet, null)
        root.findViewById<TextView>(R.id.nativeuikit_sheet_title).showText(request.getString(TITLE))
        root.findViewById<TextView>(R.id.nativeuikit_sheet_message).showText(request.getString(MESSAGE))
        val container = root.findViewById<LinearLayout>(R.id.nativeuikit_sheet_items)
        val titles = request.getStringArrayList(ITEMS).orEmpty()
        val icons = request.getStringArrayList(ICONS).orEmpty()
        val destructive = request.getBooleanArray(DESTRUCTIVE) ?: BooleanArray(titles.size)
        val error = MaterialColors.getColor(context, androidx.appcompat.R.attr.colorError, 0)
        titles.forEachIndexed { index, title ->
            val row = addRow(container, title) { deliver(bundleOf(INDEX to index)) }
            setIcon(context, row, icons.getOrNull(index))
            if (destructive[index]) row.setTextColor(error)
        }
        val cancelTitle = request.getString(CANCEL) ?: context.getString(R.string.nativeuikit_cancel)
        val cancel = addRow(container, cancelTitle) { dialog.cancel() }
        tint?.let { cancel.setTextColor(it) }
        dialog.setContentView(root)
        return dialog
    }

    private fun addRow(
        container: LinearLayout,
        title: String,
        onClick: () -> Unit,
    ): TextView {
        val row = LayoutInflater.from(container.context).inflate(R.layout.nativeuikit_sheet_item, container, false) as TextView
        row.text = title
        row.setOnClickListener { onClick() }
        ViewCompat.setAccessibilityDelegate(
            row,
            object : AccessibilityDelegateCompat() {
                override fun onInitializeAccessibilityNodeInfo(
                    host: View,
                    info: AccessibilityNodeInfoCompat,
                ) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.className = Button::class.java.name
                }
            },
        )
        container.addView(row)
        return row
    }

    private fun setIcon(
        context: Context,
        row: TextView,
        name: String?,
    ) {
        val icon = Icons.drawable(context, name) ?: return
        icon.setTint(row.currentTextColor)
        row.setCompoundDrawablesRelativeWithIntrinsicBounds(icon, null, null, null)
    }

    private fun TextView.showText(value: String?) {
        text = value
        visibility = if (value.isNullOrBlank()) View.GONE else View.VISIBLE
    }
}
