package io.github.thesua7.nativeuikit

import android.content.DialogInterface
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.TextView
import androidx.appcompat.app.AlertDialog
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.textfield.TextInputEditText
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.AnchorRect
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.model.MenuItem
import io.github.thesua7.nativeuikit.model.TextInputRequest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog
import org.robolectric.shadows.ShadowPopupMenu

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class DialogComponentsTest {
    private val sheet = ActionSheetRequest("Photo", items = listOf(MenuItem("Copy"), MenuItem("Delete", isDestructive = true)))

    private fun sheetRows(): List<TextView> {
        val dialog = ShadowDialog.getLatestDialog() as BottomSheetDialog
        val container = dialog.findViewById<ViewGroup>(R.id.nativeuikit_sheet_items)!!
        return (0 until container.childCount).map { container.getChildAt(it) as TextView }
    }

    @Test
    @Config(qualifiers = "ar-ldrtl")
    fun actionSheetMirrorsInRightToLeftLayouts() {
        val host = TestHost()
        host.controller
            .get()
            .applicationInfo.flags =
            host.controller
                .get()
                .applicationInfo.flags or android.content.pm.ApplicationInfo.FLAG_SUPPORTS_RTL
        host.collect<Int> { actionSheet(sheet, callback = it) }
        val rows = sheetRows()
        assertEquals(android.view.View.LAYOUT_DIRECTION_RTL, rows.first().layoutDirection)
    }

    @Test
    fun actionSheetReturnsIndex() {
        val host = TestHost()
        val results = host.collect<Int> { actionSheet(sheet, callback = it) }
        val rows = sheetRows()
        assertEquals(listOf("Copy", "Delete", "Cancel"), rows.map { it.text.toString() })
        rows[1].performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success(1)), results)
    }

    @Test
    fun actionSheetCancelRowReturnsNull() {
        val host = TestHost()
        val results = host.collect<Int> { actionSheet(sheet, callback = it) }
        sheetRows().last().performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    fun textInputReturnsTypedText() {
        val host = TestHost()
        val request = TextInputRequest("Name", initialText = "Al", maxLength = 5)
        val results = host.collect<String> { textInput(request, callback = it) }
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        val field = dialog.findViewById<TextInputEditText>(R.id.nativeuikit_input)!!
        assertEquals("Al", field.text.toString())
        field.setText("Alice!!")
        assertEquals("Alice", field.text.toString())
        dialog.getButton(DialogInterface.BUTTON_POSITIVE).performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success("Alice")), results)
    }

    @Test
    fun secureTextInputSetsFlagSecure() {
        val host = TestHost()
        val results = host.collect<String> { textInput(TextInputRequest("PIN", isSecure = true), callback = it) }
        val dialog = ShadowDialog.getLatestDialog() as AlertDialog
        val flags = dialog.window!!.attributes.flags
        assertNotEquals(0, flags and WindowManager.LayoutParams.FLAG_SECURE)
        dialog.getButton(DialogInterface.BUTTON_NEGATIVE).performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success<String>(null)), results)
    }

    @Test
    fun contextMenuReturnsChosenItemAndRemovesAnchor() {
        val host = TestHost()
        val content = host.controller.get().findViewById<ViewGroup>(android.R.id.content)
        val before = content.childCount
        val results =
            host.collect<Int> {
                contextMenu(
                    ContextMenuRequest(listOf(MenuItem("Copy"), MenuItem("Paste")), AnchorRect(10.0, 20.0, 50.0, 30.0)),
                    callback = it,
                )
            }
        val popup = ShadowPopupMenu.getLatestPopupMenu()
        assertEquals(before + 1, content.childCount)
        shadowOf(popup).onMenuItemClickListener.onMenuItemClick(popup.menu.getItem(1))
        popup.dismiss()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success(1)), results)
        assertEquals(before, content.childCount)
    }

    @Test
    fun contextMenuDismissReturnsNull() {
        val host = TestHost()
        val results =
            host.collect<Int> {
                contextMenu(ContextMenuRequest(listOf(MenuItem("Copy")), AnchorRect(0.0, 0.0, 1.0, 1.0)), callback = it)
            }
        ShadowPopupMenu.getLatestPopupMenu().dismiss()
        host.idle()
        assertTrue(results.single() == NativeUIResult.Success<Int>(null))
    }

    private fun shadowOf(popup: android.widget.PopupMenu): ShadowPopupMenu = org.robolectric.Shadows.shadowOf(popup)
}
