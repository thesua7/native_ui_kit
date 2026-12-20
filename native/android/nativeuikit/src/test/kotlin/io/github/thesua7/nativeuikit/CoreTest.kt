package io.github.thesua7.nativeuikit

import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.OnceCallback
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.model.NativeUITheme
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
}

fun assertInvalid(block: () -> Unit) {
    val error = assertThrows(NativeUIException::class.java, block)
    assertEquals(NativeUIException.Code.INVALID_ARGUMENT, error.code)
}
