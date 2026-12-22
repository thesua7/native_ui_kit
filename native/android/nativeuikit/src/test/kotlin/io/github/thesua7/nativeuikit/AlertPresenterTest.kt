package io.github.thesua7.nativeuikit

import android.app.Activity
import android.content.DialogInterface
import androidx.appcompat.app.AlertDialog
import androidx.fragment.app.FragmentActivity
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.ActionStyle
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.DialogAction
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class AlertPresenterTest {
    private val request =
        AlertRequest(
            "Delete?",
            "This cannot be undone.",
            listOf(DialogAction("Cancel", ActionStyle.CANCEL), DialogAction("Delete", ActionStyle.DESTRUCTIVE)),
        )

    private fun <A : Activity> start(type: Class<A>): Pair<ActivityController<A>, NativeUI> {
        val controller = Robolectric.buildActivity(type).setup()
        val provider = WeakActivityProvider().apply { attach(controller.get()) }
        return controller to NativeUI(provider)
    }

    private fun idle() = shadowOf(android.os.Looper.getMainLooper()).idle()

    private fun latestAlert(): AlertDialog = ShadowDialog.getLatestDialog() as AlertDialog

    @Test
    fun fragmentAlertReturnsChosenIndex() {
        val (_, ui) = start(FragmentActivity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        idle()
        latestAlert().getButton(DialogInterface.BUTTON_POSITIVE).performClick()
        idle()
        assertEquals(listOf(NativeUIResult.Success(1)), results)
    }

    @Test
    fun cancelButtonReturnsNull() {
        val (_, ui) = start(FragmentActivity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        idle()
        latestAlert().getButton(DialogInterface.BUTTON_NEGATIVE).performClick()
        idle()
        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    fun plainActivityAlertWorksAndBackCancels() {
        val (_, ui) = start(Activity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        idle()
        latestAlert().cancel()
        idle()
        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    @Config(sdk = [35])
    fun systemBackOnFragmentDialogCancels() {
        val (_, ui) = start(FragmentActivity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        idle()
        @Suppress("DEPRECATION")
        latestAlert().onBackPressed()
        idle()
        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    fun rotationKeepsDialogAndDeliversResult() {
        val (controller, ui) = start(FragmentActivity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        idle()
        val recreated = controller.recreate()
        ui.onActivityRecreated(recreated.get())
        idle()
        val restored =
            recreated
                .get()
                .supportFragmentManager.fragments
                .firstOrNull()
        assertNotNull(restored)
        latestAlert().getButton(DialogInterface.BUTTON_POSITIVE).performClick()
        idle()
        assertEquals(listOf(NativeUIResult.Success(1)), results)
    }

    @Test
    fun stoppedActivityFailsWithBackgroundError() {
        val (controller, ui) = start(FragmentActivity::class.java)
        controller.pause().stop()
        var result: NativeUIResult<Int>? = null
        ui.alert(request) { result = it }
        idle()
        assertEquals(NativeUIException.Code.APP_IN_BACKGROUND, (result as NativeUIResult.Failure).error.code)
    }

    @Test
    fun cancelAllCompletesWithNull() {
        val (_, ui) = start(FragmentActivity::class.java)
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(request) { results += it }
        ui.alert(request) { results += it }
        ui.cancelAll()
        idle()
        assertEquals(2, results.count { it == NativeUIResult.Success<Int>(null) })
    }

    @Test
    fun invalidRequestFails() {
        val (_, ui) = start(FragmentActivity::class.java)
        var result: NativeUIResult<Int>? = null
        ui.alert(AlertRequest(null)) { result = it }
        assertEquals(NativeUIException.Code.INVALID_ARGUMENT, (result as NativeUIResult.Failure).error.code)
    }
}
