package io.github.thesua7.nativeuikit

import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.OnceCallback
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.AnchorRect
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.model.MenuItem
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.TextInputRequest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class CoreTest {
    @Test
    fun onceCallbackRunsOnce() {
        val values = mutableListOf<Int>()
        val once = OnceCallback<Int> { values += it }
        once(1)
        once(2)
        assertEquals(listOf(1), values)
        assertTrue(once.isCompleted)
    }

    @Test
    fun themeMergeKeepsBaseWhenOverrideIsDefault() {
        val base = NativeUITheme(tintColor = 0xFF00FF00.toInt(), appearance = Appearance.DARK)
        assertEquals(base, base.merged(NativeUITheme()))
        assertEquals(base, base.merged(null))
        val merged = base.merged(NativeUITheme(appearance = Appearance.LIGHT))
        assertEquals(Appearance.LIGHT, merged.appearance)
        assertEquals(base.tintColor, merged.tintColor)
    }

    @Test
    fun alertValidation() {
        AlertRequest("Hi").validate()
        assertInvalid { AlertRequest(" ").validate() }
        assertInvalid { AlertRequest("Hi", actions = listOf(DialogAction(""))).validate() }
        assertInvalid {
            AlertRequest(
                "Hi",
                actions = listOf(DialogAction("A", ActionStyle.CANCEL), DialogAction("B", ActionStyle.CANCEL)),
            ).validate()
        }
    }

    @Test
    fun menuAndInputValidation() {
        val anchor = AnchorRect(0.0, 0.0, 10.0, 10.0)
        ActionSheetRequest(items = listOf(MenuItem("A"))).validate()
        assertInvalid { ActionSheetRequest(items = emptyList()).validate() }
        assertInvalid { ActionSheetRequest(items = listOf(MenuItem(" "))).validate() }
        assertInvalid { ContextMenuRequest(listOf(MenuItem("A")), AnchorRect(Double.NaN, 0.0, 1.0, 1.0)).validate() }
        assertInvalid { ContextMenuRequest(listOf(MenuItem("A")), anchor.copy(width = -1.0)).validate() }
        TextInputRequest("Name", maxLength = 3).validate()
        assertInvalid { TextInputRequest(null).validate() }
        assertInvalid { TextInputRequest("Name", maxLength = 0).validate() }
        assertInvalid { TextInputRequest("Name", initialText = "long", maxLength = 2).validate() }
    }
}

fun assertInvalid(block: () -> Unit) {
    val error = assertThrows(NativeUIException::class.java, block)
    assertEquals(NativeUIException.Code.INVALID_ARGUMENT, error.code)
}
