package io.github.thesua7.nativeuikit

import android.os.Looper
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentActivity
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog

/** What the Flutter plugin does when its engine or activity goes away: detach, then cancel everything. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class LifecycleTest {
    @Test
    fun engineDetachCompletesEverythingAndReleasesTheActivity() {
        val controller = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        val activities = WeakActivityProvider().apply { attach(controller.get()) }
        val ui = NativeUI(activities)
        val results = mutableListOf<Any?>()
        ui.alert(AlertRequest("Visible")) { results += it }
        ui.alert(AlertRequest("Queued")) { results += it }
        ui.toast(ToastRequest("Hi")) { results += it }
        ui.showLoading("Busy") { }
        idle()

        activities.detach()
        ui.cancelAll()
        idle()

        assertEquals(3, results.size)
        assertTrue(results.count { it == NativeUIResult.Success<Int>(null) } == 2)
        assertTrue(results.contains(NativeUIResult.Success(false)))
        assertTrue(
            controller
                .get()
                .supportFragmentManager.fragments
                .none { it is DialogFragment && it.isAdded && !it.isRemoving },
        )
        assertTrue(!ShadowDialog.getLatestDialog().isShowing)
        assertNull(activities.currentActivity())
    }

    @Test
    fun callsAfterDetachFailWithNoPresenter() {
        val activities = WeakActivityProvider()
        val ui = NativeUI(activities)
        var result: NativeUIResult<Int>? = null
        ui.alert(AlertRequest("Hi")) { result = it }
        idle()
        assertEquals(NativeUIException.Code.NO_PRESENTER, (result as NativeUIResult.Failure).error.code)
    }

    @Test
    fun plainActivityDestroyedCompletesTheVisibleDialogWithNull() {
        val controller = Robolectric.buildActivity(android.app.Activity::class.java).setup()
        controller.get().setTheme(com.google.android.material.R.style.Theme_Material3_DayNight)
        val ui = NativeUI(WeakActivityProvider().apply { attach(controller.get()) })
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(AlertRequest("Rotate me")) { results += it }
        idle()
        assertTrue(ShadowDialog.getLatestDialog().isShowing)

        controller.pause().stop().destroy()
        idle()

        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    fun finishedFragmentActivityCompletesPendingDialogsWithNull() {
        val controller = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        val ui = NativeUI(WeakActivityProvider().apply { attach(controller.get()) })
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.alert(AlertRequest("Bye")) { results += it }
        idle()

        controller.get().finish()
        controller.pause().stop().destroy()
        idle()

        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }

    @Test
    fun contextMenuOfADestroyedActivityCompletesWithNull() {
        val controller = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        val ui = NativeUI(WeakActivityProvider().apply { attach(controller.get()) })
        val results = mutableListOf<NativeUIResult<Int>>()
        ui.contextMenu(
            io.github.thesua7.nativeuikit.model.ContextMenuRequest(
                items =
                    listOf(
                        io.github.thesua7.nativeuikit.model
                            .MenuItem("Copy"),
                    ),
                anchor =
                    io.github.thesua7.nativeuikit.model
                        .AnchorRect(10.0, 10.0, 40.0, 20.0),
            ),
        ) { results += it }
        idle()
        controller.pause().stop().destroy()
        idle()
        assertEquals(listOf(NativeUIResult.Success<Int>(null)), results)
    }
}

private fun idle() = shadowOf(Looper.getMainLooper()).idle()
