package io.github.thesua7.nativeuikit

import android.app.Activity
import android.content.DialogInterface
import androidx.appcompat.app.AlertDialog
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.TextCheck
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TextInputRules
import io.github.thesua7.nativeuikit.model.TextInputValidator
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
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog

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
    fun confirmIsDisabledUntilValidAndErrorShowsAfterFirstEdit() {
        val host = TestHost()
        val rules = TextInputRules(required = true, requiredError = "Name is required", minLength = 2, minLengthError = "At least 2")
        val results = host.collect<String> { textInput(TextInputRequest("Name", rules = rules), callback = it) }
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        val field = dialog.findViewById<TextInputEditText>(R.id.nativeuikit_input)!!
        val layout = dialog.findViewById<TextInputLayout>(R.id.nativeuikit_input_layout)!!
        val ok = dialog.getButton(DialogInterface.BUTTON_POSITIVE)
        assertFalse(ok.isEnabled)
        assertNull("No error before the first edit", layout.error)

        field.setText("A")
        assertFalse(ok.isEnabled)
        assertEquals("At least 2", layout.error)
        field.setText(" ")
        assertEquals("Name is required", layout.error)

        field.setText("Al ")
        assertTrue(ok.isEnabled)
        assertNull(layout.error)
        ok.performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success("Al ")), results)
        assertFalse(dialog.isShowing)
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
