package io.github.thesua7.nativeuikit.presenters

import android.app.Dialog
import android.content.Context
import android.os.Bundle
import android.text.InputFilter
import android.text.InputType
import android.view.LayoutInflater
import android.view.WindowManager
import androidx.core.os.bundleOf
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.KeyboardType
import io.github.thesua7.nativeuikit.model.TextCheck
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TextInputRules
import io.github.thesua7.nativeuikit.model.TextInputValidator
import io.github.thesua7.nativeuikit.ui.DialogContent

/** Builds a Material 3 dialog with one `TextInputLayout`. */
internal object TextInputContent : DialogContent {
    const val KIND = "textInput"
    private const val TITLE = "title"
    private const val MESSAGE = "message"
    private const val PLACEHOLDER = "placeholder"
    private const val INITIAL = "initial"
    private const val KEYBOARD = "keyboard"
    private const val SECURE = "secure"
    private const val MAX_LENGTH = "maxLength"
    private const val CONFIRM = "confirm"
    private const val CANCEL = "cancel"
    private const val TEXT = "text"
    private const val REQUIRED = "required"
    private const val REQUIRED_ERROR = "requiredError"
    private const val MIN_LENGTH = "minLength"
    private const val MIN_LENGTH_ERROR = "minLengthError"
    private const val PATTERN = "pattern"
    private const val PATTERN_ERROR = "patternError"

    fun toBundle(request: TextInputRequest): Bundle =
        bundleOf(
            TITLE to request.title,
            MESSAGE to request.message,
            PLACEHOLDER to request.placeholder,
            INITIAL to request.initialText,
            KEYBOARD to request.keyboard.ordinal,
            SECURE to request.isSecure,
            MAX_LENGTH to (request.maxLength ?: 0),
            CONFIRM to request.confirmTitle,
            CANCEL to request.cancelTitle,
            REQUIRED to request.rules.required,
            REQUIRED_ERROR to request.rules.requiredError,
            MIN_LENGTH to (request.rules.minLength ?: -1),
            MIN_LENGTH_ERROR to request.rules.minLengthError,
            PATTERN to request.rules.pattern,
            PATTERN_ERROR to request.rules.patternError,
        )

    private fun rulesOf(request: Bundle): TextInputRules =
        TextInputRules(
            required = request.getBoolean(REQUIRED),
            requiredError = request.getString(REQUIRED_ERROR),
            minLength = request.getInt(MIN_LENGTH, -1).takeIf { it >= 0 },
            minLengthError = request.getString(MIN_LENGTH_ERROR),
            pattern = request.getString(PATTERN),
            patternError = request.getString(PATTERN_ERROR),
        )

    fun resultOf(bundle: Bundle?): String? = bundle?.getString(TEXT)

    override fun create(
        context: Context,
        request: Bundle,
        tint: Int?,
        deliver: (Bundle?) -> Unit,
    ): Dialog {
        val root = LayoutInflater.from(context).inflate(R.layout.nativeuikit_text_input, null)
        val layout = root.findViewById<TextInputLayout>(R.id.nativeuikit_input_layout)
        val field = root.findViewById<TextInputEditText>(R.id.nativeuikit_input)
        val secure = request.getBoolean(SECURE)
        val maxLength = request.getInt(MAX_LENGTH)
        layout.hint = request.getString(PLACEHOLDER)
        field.inputType = inputType(KeyboardType.entries[request.getInt(KEYBOARD)], secure)
        if (secure) layout.endIconMode = TextInputLayout.END_ICON_PASSWORD_TOGGLE
        if (maxLength > 0) {
            field.filters = arrayOf(InputFilter.LengthFilter(maxLength))
            layout.isCounterEnabled = true
            layout.counterMaxLength = maxLength
        }
        field.setText(request.getString(INITIAL))
        field.setSelection(field.text?.length ?: 0)
        val dialog =
            MaterialAlertDialogBuilder(context)
                .setTitle(request.getString(TITLE))
                .setMessage(request.getString(MESSAGE))
                .setView(root)
                .setPositiveButton(request.getString(CONFIRM) ?: context.getString(R.string.nativeuikit_ok), null)
                .setNegativeButton(request.getString(CANCEL) ?: context.getString(R.string.nativeuikit_cancel)) { _, _ ->
                    deliver(null)
                }.create()
        dialog.window?.let { window ->
            window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE)
            if (secure) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        // The regex is compiled once here, never in the text watcher.
        val rules = rulesOf(request)
        val validator = if (rules.isEmpty) null else runCatching { TextInputValidator(rules, maxLength.takeIf { it > 0 }) }.getOrNull()
        dialog.setOnShowListener {
            field.requestFocus()
            val confirm = dialog.getButton(Dialog.BUTTON_POSITIVE)
            tint?.let { color -> confirm?.setTextColor(color) }
            confirm?.setOnClickListener {
                val text = field.text?.toString().orEmpty()
                // Defence in depth: the button is disabled while invalid.
                if (validator == null || validator.check(text) == TextCheck.Valid) deliver(bundleOf(TEXT to text))
            }
            if (validator != null && confirm != null) ValidationWatcher.attach(validator, field, layout, confirm)
        }
        return dialog
    }

    private fun inputType(
        keyboard: KeyboardType,
        secure: Boolean,
    ): Int =
        when (keyboard) {
            KeyboardType.TEXT -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            KeyboardType.EMAIL -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
            KeyboardType.NUMBER -> InputType.TYPE_CLASS_NUMBER
            KeyboardType.DECIMAL -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
            KeyboardType.PHONE -> InputType.TYPE_CLASS_PHONE
            KeyboardType.URL -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI
        }.let { base ->
            when {
                !secure -> base
                keyboard == KeyboardType.NUMBER -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD
                else -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            }
        }
}
