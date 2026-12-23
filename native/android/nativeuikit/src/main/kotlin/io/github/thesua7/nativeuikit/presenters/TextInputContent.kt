package io.github.thesua7.nativeuikit.presenters

import android.app.Dialog
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.text.InputFilter
import android.text.InputType
import android.text.Spanned
import android.text.method.DigitsKeyListener
import android.view.KeyEvent
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.view.inputmethod.BaseInputConnection
import android.view.inputmethod.EditorInfo
import androidx.core.os.bundleOf
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.KeyboardType
import io.github.thesua7.nativeuikit.model.TextContentType
import io.github.thesua7.nativeuikit.model.TextFormat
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
    private const val LABEL = "label"
    private const val CONTENT_TYPE = "contentType"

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
            LABEL to request.label,
            CONTENT_TYPE to (request.contentType?.ordinal ?: -1),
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
        val keyboard = KeyboardType.entries[request.getInt(KEYBOARD)]
        configureField(layout, field, request, keyboard)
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
        val normalize = { text: String -> TextFormat.normalize(text, keyboard) }
        dialog.setOnShowListener {
            showKeyboard(dialog, field)
            val confirm = dialog.getButton(Dialog.BUTTON_POSITIVE) ?: return@setOnShowListener
            tint?.let(confirm::setTextColor)
            val watcher = validator?.let { ValidationWatcher.attach(it, layout, normalize) }
            confirm.setOnClickListener {
                val text = field.text?.toString().orEmpty()
                // Invalid text keeps the dialog open and shows the error (Material: never a disabled OK).
                if (watcher == null || watcher.submit(text)) deliver(bundleOf(TEXT to normalize(text)))
            }
            field.setOnEditorActionListener { _, actionId, event ->
                val enter = event?.keyCode == KeyEvent.KEYCODE_ENTER && event.action == KeyEvent.ACTION_DOWN
                (actionId == EditorInfo.IME_ACTION_DONE || enter).also { if (it) confirm.performClick() }
            }
        }
        return dialog
    }

    /** Label, keyboard, autofill, length limit and initial text of the field. */
    private fun configureField(
        layout: TextInputLayout,
        field: TextInputEditText,
        request: Bundle,
        keyboard: KeyboardType,
    ) {
        val secure = request.getBoolean(SECURE)
        val maxLength = request.getInt(MAX_LENGTH)
        val contentType = TextContentType.entries.getOrNull(request.getInt(CONTENT_TYPE, -1))
        val label = request.getString(LABEL)
        val placeholder = request.getString(PLACEHOLDER)
        // With a label the placeholder is an example shown inside the empty field.
        layout.hint = label ?: placeholder
        if (label != null && placeholder != null) layout.placeholderText = placeholder
        field.inputType = inputType(keyboard, secure, contentType)
        if (keyboard == KeyboardType.DECIMAL && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Accepts the locale's separator (e.g. "," in de/fr); the result is normalised to ".".
            field.keyListener = DigitsKeyListener.getInstance(java.util.Locale.getDefault(), false, true)
        }
        applyAutofill(field, secure, contentType)
        if (secure) layout.endIconMode = TextInputLayout.END_ICON_PASSWORD_TOGGLE
        if (maxLength > 0) {
            field.filters = arrayOf(GraphemeLengthFilter(maxLength))
            layout.isCounterEnabled = true
            layout.counterMaxLength = maxLength
            layout.setLengthCounter { TextFormat.graphemeCount(it ?: "") }
        }
        field.setText(request.getString(INITIAL))
        field.setSelection(field.text?.length ?: 0)
        field.imeOptions = EditorInfo.IME_ACTION_DONE
    }

    private fun applyAutofill(
        field: View,
        secure: Boolean,
        contentType: TextContentType?,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val hint = autofillHint(contentType ?: if (secure) TextContentType.PASSWORD else null)
        if (hint == null) {
            field.importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO
        } else {
            field.setAutofillHints(hint)
            field.importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_YES
        }
    }

    /** Autofill hint strings (the values of androidx.autofill `HintConstants`). */
    internal fun autofillHint(type: TextContentType?): String? =
        when (type) {
            null, TextContentType.URL -> null
            TextContentType.USERNAME -> "username"
            TextContentType.PASSWORD -> "password"
            TextContentType.NEW_PASSWORD -> "newPassword"
            TextContentType.ONE_TIME_CODE -> "smsOTPCode"
            TextContentType.EMAIL -> "emailAddress"
            TextContentType.PHONE -> "phone"
            TextContentType.NAME -> "personName"
            TextContentType.GIVEN_NAME -> "personGivenName"
            TextContentType.FAMILY_NAME -> "personFamilyName"
            TextContentType.POSTAL_CODE -> "postalCode"
        }

    internal fun inputType(
        keyboard: KeyboardType,
        secure: Boolean,
        contentType: TextContentType? = null,
    ): Int {
        val text = InputType.TYPE_CLASS_TEXT
        val noSuggestions = InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        val base =
            when (keyboard) {
                KeyboardType.TEXT -> textType(contentType)
                KeyboardType.EMAIL -> text or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS or noSuggestions
                KeyboardType.NUMBER -> InputType.TYPE_CLASS_NUMBER
                KeyboardType.DECIMAL -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
                KeyboardType.PHONE -> InputType.TYPE_CLASS_PHONE
                KeyboardType.URL -> text or InputType.TYPE_TEXT_VARIATION_URI or noSuggestions
            }
        return when {
            !secure -> base
            keyboard == KeyboardType.NUMBER -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD
            else -> text or InputType.TYPE_TEXT_VARIATION_PASSWORD
        }
    }

    /** The text keyboard's variation and flags for what the field holds. */
    private fun textType(contentType: TextContentType?): Int {
        val text = InputType.TYPE_CLASS_TEXT
        val noSuggestions = InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        return when (contentType) {
            TextContentType.EMAIL -> text or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS or noSuggestions
            TextContentType.URL -> text or InputType.TYPE_TEXT_VARIATION_URI or noSuggestions
            TextContentType.NAME, TextContentType.GIVEN_NAME, TextContentType.FAMILY_NAME ->
                text or InputType.TYPE_TEXT_VARIATION_PERSON_NAME or InputType.TYPE_TEXT_FLAG_CAP_WORDS
            TextContentType.USERNAME, TextContentType.ONE_TIME_CODE -> text or noSuggestions
            TextContentType.POSTAL_CODE -> text or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or noSuggestions
            else -> text or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
        }
    }
}

/**
 * Limits text to [max] user-perceived characters, paste included. Text being composed by an IME
 * (e.g. Japanese, Chinese or phonetic Bengali) is left alone and trimmed once committed, so the
 * composition never breaks.
 */
internal class GraphemeLengthFilter(
    private val max: Int,
) : InputFilter {
    override fun filter(
        source: CharSequence,
        start: Int,
        end: Int,
        dest: Spanned,
        dstart: Int,
        dend: Int,
    ): CharSequence? {
        val composing = source is android.text.Spannable && BaseInputConnection.getComposingSpanStart(source) >= 0
        val inserted = source.subSequence(start, end)
        val kept = StringBuilder(dest).delete(dstart, dend)
        val fits = TextFormat.graphemeCount(StringBuilder(kept).insert(dstart, inserted)) <= max
        val room = max - TextFormat.graphemeCount(kept)
        return when {
            composing || fits -> null
            room <= 0 -> ""
            else -> TextFormat.prefixGraphemes(inserted, room)
        }
    }
}

/**
 * Focuses [field] and opens the keyboard once the dialog window has focus. Asking earlier is
 * ignored by the IME ("view is not served"), so the soft-input mode alone is not enough.
 */
internal fun showKeyboard(
    dialog: Dialog,
    field: View,
) {
    field.requestFocus()
    val window = dialog.window ?: return
    field.post {
        WindowCompat.getInsetsController(window, field).show(WindowInsetsCompat.Type.ime())
    }
}
