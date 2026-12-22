package io.github.thesua7.nativeuikit

import android.app.Activity
import android.content.DialogInterface
import android.os.Looper
import android.text.InputType
import android.view.inputmethod.EditorInfo
import androidx.appcompat.app.AlertDialog
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.KeyboardType
import io.github.thesua7.nativeuikit.model.TextCheck
import io.github.thesua7.nativeuikit.model.TextContentType
import io.github.thesua7.nativeuikit.model.TextFormat
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TextInputRules
import io.github.thesua7.nativeuikit.model.TextInputValidator
import io.github.thesua7.nativeuikit.presenters.TextInputContent
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog
import java.time.Duration

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class TextInputRulesTest {
    private fun invalid(error: String?) = TextCheck.Invalid(error)

    @Test
    fun requiredTreatsWhitespaceAsEmpty() {
        val check = TextInputValidator(TextInputRules(required = true, requiredError = "Required"))
        assertEquals(invalid("Required"), check.check(""))
        assertEquals(invalid("Required"), check.check("  \n"))
        assertEquals(TextCheck.Valid, check.check("a"))
    }

    @Test
    fun minLengthCountsTypedCharacters() {
        val check = TextInputValidator(TextInputRules(minLength = 3, minLengthError = "Too short"))
        assertEquals(invalid("Too short"), check.check("ab"))
        assertEquals(TextCheck.Valid, check.check("abc"))
        assertEquals(TextCheck.Valid, check.check(""))
    }

    @Test
    fun patternMustMatchTheWholeText() {
        val check = TextInputValidator(TextInputRules(pattern = "[0-9]{4}", patternError = "4 digits"))
        assertEquals(TextCheck.Valid, check.check("1234"))
        assertEquals(invalid("4 digits"), check.check("12345"))
        assertEquals(invalid("4 digits"), check.check("a1234"))
    }

    @Test
    fun firstFailingRuleWinsAndMissingErrorTextIsNull() {
        val rules = TextInputRules(true, "Required", 5, null, "[a-z]+", "Letters")
        val check = TextInputValidator(rules)
        assertEquals(invalid("Required"), check.check(" "))
        assertEquals(invalid(null), check.check("ABC"))
        assertEquals(invalid("Letters"), check.check("ABCDE"))
        assertEquals(TextCheck.Valid, check.check("abcde"))
    }

    @Test
    fun invalidRulesAreRejectedBeforeShowing() {
        val cases =
            listOf(
                TextInputRules(pattern = "([") to null,
                TextInputRules(minLength = -1) to null,
                TextInputRules(minLength = 5) to 4,
                TextInputRules(required = true) to null,
                TextInputRules(required = true, requiredError = "  ") to null,
            )
        val host = TestHost()
        for ((rules, max) in cases) {
            try {
                TextInputRequest("T", maxLength = max, rules = rules).validate()
                fail("Expected invalid_argument for $rules")
            } catch (expected: NativeUIException) {
                assertEquals("invalid_argument", expected.code.value)
            }
            val results = host.collect<String> { textInput(TextInputRequest("T", maxLength = max, rules = rules), callback = it) }
            assertTrue(results.single() is NativeUIResult.Failure)
        }
        assertTrue(
            host.controller
                .get()
                .supportFragmentManager.fragments
                .isEmpty(),
        )
    }

    @Test
    fun errorShowsAfterSubmitOrPauseThenLive() {
        val host = TestHost()
        val rules = TextInputRules(required = true, requiredError = "Name is required", minLength = 2, minLengthError = "At least 2")
        val results = host.collect<String> { textInput(TextInputRequest("Name", rules = rules), callback = it) }
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        val field = dialog.findViewById<TextInputEditText>(R.id.nativeuikit_input)!!
        val layout = dialog.findViewById<TextInputLayout>(R.id.nativeuikit_input_layout)!!
        val ok = dialog.getButton(DialogInterface.BUTTON_POSITIVE)
        assertTrue("Material: OK is never disabled", ok.isEnabled)

        field.setText("A")
        assertNull("No error on the first keystroke", layout.error)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(900))
        assertEquals("A typing pause shows it", "At least 2", layout.error)
        field.setText("Al")
        assertNull("Cleared as soon as fixed", layout.error)
        field.setText(" ")
        assertEquals("Live after the first error", "Name is required", layout.error)

        field.setText("")
        layout.error = null
        ok.performClick()
        host.idle()
        assertTrue("Invalid submit keeps the dialog open", dialog.isShowing)
        assertEquals("Name is required", layout.error)

        field.setText("Al ")
        field.onEditorAction(EditorInfo.IME_ACTION_DONE)
        host.idle()
        assertEquals("Keyboard Done submits", listOf(NativeUIResult.Success("Al ")), results)
        assertFalse(dialog.isShowing)
    }

    @Test
    fun graphemeLimitCountsWhatUsersSeeAndDecimalIsNormalised() {
        assertEquals(1, TextFormat.graphemeCount("👍🏽"))
        assertEquals("👍🏽a", TextFormat.prefixGraphemes("👍🏽ab", 2))
        assertEquals("12.5", TextFormat.normalize("১২,৫", KeyboardType.DECIMAL, ','))
        assertEquals("0123", TextFormat.normalize("০১২৩", KeyboardType.NUMBER))
        assertEquals("12.5", TextFormat.filter("1a2.,5", KeyboardType.DECIMAL, ','))
        assertEquals("125", TextFormat.filter("1-2 5", KeyboardType.NUMBER))

        val host = TestHost()
        val results =
            host.collect<String> {
                textInput(
                    TextInputRequest("Amount", keyboard = KeyboardType.DECIMAL, maxLength = 3, label = "Amount", placeholder = "0.00"),
                    callback = it,
                )
            }
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        val field = dialog.findViewById<TextInputEditText>(R.id.nativeuikit_input)!!
        val layout = dialog.findViewById<TextInputLayout>(R.id.nativeuikit_input_layout)!!
        assertEquals("Amount", layout.hint)
        assertEquals("0.00", layout.placeholderText)
        field.setText("👍🏽👍🏽👍🏽👍🏽")
        assertEquals(3, TextFormat.graphemeCount(field.text!!))
        field.setText("1,5")
        dialog.getButton(DialogInterface.BUTTON_POSITIVE).performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success("1.5")), results)
    }

    @Test
    fun contentTypeSetsAutofillAndKeyboardFlags() {
        assertEquals("emailAddress", TextInputContent.autofillHint(TextContentType.EMAIL))
        assertEquals("smsOTPCode", TextInputContent.autofillHint(TextContentType.ONE_TIME_CODE))
        assertNull(TextInputContent.autofillHint(null))
        val email = TextInputContent.inputType(KeyboardType.TEXT, false, TextContentType.EMAIL)
        assertTrue(email and InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS != 0)
        assertTrue(email and InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS != 0)
        val name = TextInputContent.inputType(KeyboardType.TEXT, false, TextContentType.NAME)
        assertTrue(name and InputType.TYPE_TEXT_FLAG_CAP_WORDS != 0)
    }

    @Test
    fun cancelAlwaysWorksAndPlainActivityDialogClosesOnConfirm() {
        val host = TestHost()
        val rules = TextInputRules(required = true, requiredError = "Required")
        val cancelled = host.collect<String> { textInput(TextInputRequest("Name", rules = rules), callback = it) }
        (ShadowDialog.getLatestDialog() as AlertDialog).getButton(DialogInterface.BUTTON_NEGATIVE).performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success<String>(null)), cancelled)

        val plain = Robolectric.buildActivity(Activity::class.java).setup().get()
        val ui = NativeUI(WeakActivityProvider().apply { attach(plain) })
        val results = mutableListOf<NativeUIResult<String>>()
        ui.textInput(TextInputRequest("Name", rules = rules)) { results += it }
        host.idle()
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        dialog.findViewById<TextInputEditText>(R.id.nativeuikit_input)!!.setText("Bo")
        dialog.getButton(DialogInterface.BUTTON_POSITIVE).performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success("Bo")), results)
        assertFalse(dialog.isShowing)
    }
}
