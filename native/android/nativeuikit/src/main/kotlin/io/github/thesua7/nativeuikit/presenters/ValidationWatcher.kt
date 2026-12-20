package io.github.thesua7.nativeuikit.presenters

import android.text.Editable
import android.text.TextWatcher
import android.view.View
import android.widget.EditText
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.model.TextCheck
import io.github.thesua7.nativeuikit.model.TextInputValidator

/**
 * Validates on every text change: enables [confirm] only while valid and shows the first error
 * in the [TextInputLayout] after the first edit. Removes itself when the field leaves the window.
 */
internal class ValidationWatcher private constructor(
    private val validator: TextInputValidator,
    private val layout: TextInputLayout,
    private val confirm: View,
) : TextWatcher {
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
        val outcome = validator.check(text?.toString().orEmpty())
        confirm.isEnabled = outcome == TextCheck.Valid
        layout.error = (outcome as? TextCheck.Invalid)?.error
    }

    companion object {
        fun attach(
            validator: TextInputValidator,
            field: EditText,
            layout: TextInputLayout,
            confirm: View,
        ) {
            confirm.isEnabled = validator.check(field.text?.toString().orEmpty()) == TextCheck.Valid
            val watcher = ValidationWatcher(validator, layout, confirm)
            field.addTextChangedListener(watcher)
            field.addOnAttachStateChangeListener(
                object : View.OnAttachStateChangeListener {
                    override fun onViewAttachedToWindow(view: View) = Unit

                    override fun onViewDetachedFromWindow(view: View) {
                        field.removeTextChangedListener(watcher)
                        field.removeOnAttachStateChangeListener(this)
                    }
                },
            )
        }
    }
}
