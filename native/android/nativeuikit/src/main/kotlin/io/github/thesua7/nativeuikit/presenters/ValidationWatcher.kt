package io.github.thesua7.nativeuikit.presenters

import android.text.Editable
import android.text.TextWatcher
import android.view.View
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.TextCheck
import io.github.thesua7.nativeuikit.model.TextInputValidator

/**
 * Validates "late, then live": the first error shows after a submit attempt or a typing pause,
 * never on the first keystroke; once an error was shown, every change re-validates so it clears
 * as soon as the text is fixed. An error restored after rotation counts as already shown.
 */
internal class ValidationWatcher private constructor(
    private val validator: TextInputValidator,
    private val layout: TextInputLayout,
    private val normalize: (String) -> String,
) : TextWatcher {
    private var armed = layout.error != null
    private val showLater = Runnable { show(current()) }

    override fun beforeTextChanged(
        text: CharSequence?,
        start: Int,
        count: Int,
        after: Int,
    ): Unit = Unit

    override fun onTextChanged(
        text: CharSequence?,
        start: Int,
        before: Int,
        count: Int,
    ): Unit = Unit

    override fun afterTextChanged(text: Editable?) {
        layout.removeCallbacks(showLater)
        val outcome = validator.check(normalize(text?.toString().orEmpty()))
        when {
            outcome == TextCheck.Valid -> layout.error = null
            armed -> show(outcome)
            else -> layout.postDelayed(showLater, PAUSE_MS)
        }
    }

    /** Checks [text] for a submit attempt; shows the error and returns `false` when invalid. */
    fun submit(text: String): Boolean {
        layout.removeCallbacks(showLater)
        val outcome = validator.check(normalize(text))
        if (outcome == TextCheck.Valid) return true
        show(outcome)
        layout.editText?.requestFocus()
        return false
    }

    private fun current(): TextCheck =
        validator.check(
            normalize(
                layout.editText
                    ?.text
                    ?.toString()
                    .orEmpty(),
            ),
        )

    private fun show(outcome: TextCheck) {
        val invalid = outcome as? TextCheck.Invalid ?: return
        armed = true
        layout.error = invalid.error ?: layout.context.getString(R.string.nativeuikit_invalid)
    }

    companion object {
        /** A typing pause this long shows the first error. */
        const val PAUSE_MS = 800L

        fun attach(
            validator: TextInputValidator,
            layout: TextInputLayout,
            normalize: (String) -> String,
        ): ValidationWatcher {
            val field = requireNotNull(layout.editText)
            val watcher = ValidationWatcher(validator, layout, normalize)
            field.addTextChangedListener(watcher)
            field.addOnAttachStateChangeListener(
                object : View.OnAttachStateChangeListener {
                    override fun onViewAttachedToWindow(view: View) = Unit

                    override fun onViewDetachedFromWindow(view: View) {
                        layout.removeCallbacks(watcher.showLater)
                        field.removeTextChangedListener(watcher)
                        field.removeOnAttachStateChangeListener(this)
                    }
                },
            )
            return watcher
        }
    }
}
