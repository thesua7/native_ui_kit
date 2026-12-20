package io.github.thesua7.nativeuikit.presenters

import android.app.Dialog
import android.content.Context
import android.content.DialogInterface
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import androidx.appcompat.app.AlertDialog
import androidx.core.os.bundleOf
import com.google.android.material.color.MaterialColors
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.ui.DialogContent

/** Builds a Material 3 alert. Up to three actions are buttons; more become a list. */
internal object AlertContent : DialogContent {
    const val KIND = "alert"
    private const val TITLE = "title"
    private const val MESSAGE = "message"
    private const val ACTION_TITLES = "actionTitles"
    private const val ACTION_STYLES = "actionStyles"
    private const val INDEX = "index"
    private const val MAX_BUTTONS = 3

    fun toBundle(request: AlertRequest): Bundle =
        bundleOf(
            TITLE to request.title,
            MESSAGE to request.message,
            ACTION_TITLES to ArrayList(request.actions.map { it.title }),
            ACTION_STYLES to request.actions.map { it.style.ordinal }.toIntArray(),
        )

    fun resultOf(bundle: Bundle?): Int? = bundle?.getInt(INDEX)

    override fun create(
        context: Context,
        request: Bundle,
        tint: Int?,
        deliver: (Bundle?) -> Unit,
    ): Dialog {
        val actions = readActions(request).ifEmpty { listOf(DialogAction(context.getString(R.string.nativeuikit_ok))) }
        val builder =
            MaterialAlertDialogBuilder(context)
                .setTitle(request.getString(TITLE))
                .setMessage(request.getString(MESSAGE))
        val choose = { index: Int -> deliver(bundleOf(INDEX to index)) }
        val cancelIndex = actions.indexOfFirst { it.style == ActionStyle.CANCEL }
        val buttons =
            if (actions.size <= MAX_BUTTONS) {
                assignButtons(builder, actions, cancelIndex, choose) { deliver(null) }
            } else {
                assignList(context, builder, actions, cancelIndex, choose) { deliver(null) }
            }
        return builder.create().apply { setOnShowListener { styleButtons(this, buttons, tint) } }
    }

    private fun readActions(request: Bundle): List<DialogAction> {
        val titles = request.getStringArrayList(ACTION_TITLES).orEmpty()
        val styles = request.getIntArray(ACTION_STYLES) ?: IntArray(0)
        return titles.mapIndexed { index, title -> DialogAction(title, ActionStyle.entries[styles[index]]) }
    }

    /** Returns the style of each dialog button id that was used. */
    private fun assignButtons(
        builder: MaterialAlertDialogBuilder,
        actions: List<DialogAction>,
        cancelIndex: Int,
        choose: (Int) -> Unit,
        cancel: () -> Unit,
    ): Map<Int, ActionStyle> {
        val others = actions.indices.filter { it != cancelIndex }
        val slots = mutableMapOf<Int, Int>()
        if (cancelIndex >= 0) slots[DialogInterface.BUTTON_NEGATIVE] = cancelIndex
        others.lastOrNull()?.let { slots[DialogInterface.BUTTON_POSITIVE] = it }
        val rest = others.dropLast(1)
        rest.getOrNull(0)?.let { slots[DialogInterface.BUTTON_NEUTRAL] = it }
        rest.getOrNull(1)?.let { slots[DialogInterface.BUTTON_NEGATIVE] = it }
        slots.forEach { (button, index) ->
            val onClick = DialogInterface.OnClickListener { _, _ -> if (index == cancelIndex) cancel() else choose(index) }
            when (button) {
                DialogInterface.BUTTON_POSITIVE -> builder.setPositiveButton(actions[index].title, onClick)
                DialogInterface.BUTTON_NEGATIVE -> builder.setNegativeButton(actions[index].title, onClick)
                else -> builder.setNeutralButton(actions[index].title, onClick)
            }
        }
        return slots.mapValues { actions[it.value].style }
    }

    private fun assignList(
        context: Context,
        builder: MaterialAlertDialogBuilder,
        actions: List<DialogAction>,
        cancelIndex: Int,
        choose: (Int) -> Unit,
        cancel: () -> Unit,
    ): Map<Int, ActionStyle> {
        val others = actions.indices.filter { it != cancelIndex }
        val error = MaterialColors.getColor(context, androidx.appcompat.R.attr.colorError, 0)
        val labels =
            others
                .map { index ->
                    SpannableString(actions[index].title).apply {
                        if (actions[index].style == ActionStyle.DESTRUCTIVE) {
                            setSpan(ForegroundColorSpan(error), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                        }
                    }
                }.toTypedArray<CharSequence>()
        builder.setItems(labels) { _, which -> choose(others[which]) }
        val cancelTitle = actions.getOrNull(cancelIndex)?.title ?: context.getString(R.string.nativeuikit_cancel)
        builder.setNegativeButton(cancelTitle) { _, _ -> cancel() }
        return mapOf(DialogInterface.BUTTON_NEGATIVE to ActionStyle.CANCEL)
    }

    private fun styleButtons(
        dialog: AlertDialog,
        buttons: Map<Int, ActionStyle>,
        tint: Int?,
    ) {
        val error = MaterialColors.getColor(dialog.context, androidx.appcompat.R.attr.colorError, 0)
        buttons.forEach { (id, style) ->
            val color = if (style == ActionStyle.DESTRUCTIVE) error else tint
            color?.let { dialog.getButton(id)?.setTextColor(it) }
        }
    }
}
