package io.github.thesua7.nativeuikit

import android.content.Intent
import android.net.Uri
import android.view.HapticFeedbackConstants
import android.widget.TextView
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.feedback.Haptics
import io.github.thesua7.nativeuikit.model.Haptic
import io.github.thesua7.nativeuikit.model.LoadingEnd
import io.github.thesua7.nativeuikit.model.LoadingOptions
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.model.ToastPosition
import io.github.thesua7.nativeuikit.model.ToastRequest
import io.github.thesua7.nativeuikit.model.ToastStyle
import io.github.thesua7.nativeuikit.ui.ShareIntents
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class FeedbackTest {
    @Test
    fun shareTextBuildsPlainSendIntent() {
        val host = TestHost()
        val intent = ShareIntents.build(host.controller.get(), ShareRequest(text = "Hi", url = "https://example.com", subject = "S"))
        assertEquals(Intent.ACTION_SEND, intent.action)
        assertEquals("text/plain", intent.type)
        assertEquals("Hi\nhttps://example.com", intent.getStringExtra(Intent.EXTRA_TEXT))
    }

    @Test
    fun shareFilesUsesProviderAndCopiesOutsideFiles() {
        val activity = TestHost().controller.get()
        val inside = File(activity.cacheDir, "photo.png").apply { writeText("x") }
        val outside = File.createTempFile("doc", ".pdf", File(activity.applicationInfo.dataDir)).apply { writeText("y") }
        val intent = ShareIntents.build(activity, ShareRequest(files = listOf(inside.path, outside.path)))
        assertEquals(Intent.ACTION_SEND_MULTIPLE, intent.action)
        assertTrue(intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
        assertEquals(2, intent.clipData?.itemCount)
        val uris = (0 until 2).map { intent.clipData?.getItemAt(it)?.uri ?: Uri.EMPTY }
        assertTrue(uris.all { it.scheme == "content" && it.authority?.endsWith(".nativeuikit.fileprovider") == true })
        assertTrue(File(activity.cacheDir, "nativeuikit_share").walk().any { it.name == outside.name })
        assertEquals("*/*", intent.type)
    }

    @Test
    fun shareCompletesWhenHostResumes() {
        val host = TestHost()
        val results = host.collect<String> { share(ShareRequest(text = "Hi"), callback = it) }
        val started = shadowOf(host.controller.get()).nextStartedActivity
        assertEquals(Intent.ACTION_CHOOSER, started.action)
        host.controller.pause().resume()
        host.idle()
        assertTrue("Waits briefly for the chosen-target broadcast", results.isEmpty())
        advance(500)
        assertEquals(listOf(NativeUIResult.Success<String>(null)), results)
        assertInvalid { ShareRequest(url = "not a url").validate() }
    }

    @Test
    fun shareValidation() {
        assertInvalid { ShareRequest().validate() }
        assertInvalid { ShareRequest(files = listOf("/no/such/file")).validate() }
    }

    @Test
    fun toastActionReportsTrue() {
        val host = TestHost()
        val results = host.collect<Boolean> { toast(ToastRequest("Saved", actionTitle = "Undo"), callback = it) }
        val root = host.controller.get().findViewById<android.view.ViewGroup>(android.R.id.content)
        val action = root.findViewById<TextView>(com.google.android.material.R.id.snackbar_action)
        assertNotNull(action)
        action.performClick()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success(true)), results)
    }

    @Test
    fun newToastReplacesVisibleOne() {
        val host = TestHost()
        val first = host.collect<Boolean> { toast(ToastRequest("One"), callback = it) }
        host.collect<Boolean> { toast(ToastRequest("Two"), callback = it) }
        host.idle()
        assertEquals(listOf(NativeUIResult.Success(false)), first)
        assertInvalid { ToastRequest(" ").validate() }
    }

    @Test
    fun queuedToastWaitsAndTopToastIsPinnedWithItsIcon() {
        val host = TestHost()
        val first = host.collect<Boolean> { toast(ToastRequest("One", position = ToastPosition.TOP, offset = 8f), callback = it) }
        val second = host.collect<Boolean> { toast(ToastRequest("Two", style = ToastStyle.SUCCESS, queues = true), callback = it) }
        val root = host.controller.get().findViewById<android.view.ViewGroup>(android.R.id.content)
        val text = root.findViewById<TextView>(com.google.android.material.R.id.snackbar_text)
        assertEquals("One", text.text.toString())
        val bar =
            text.rootView
                .findViewById<android.view.View>(
                    com.google.android.material.R.id.snackbar_text,
                ).parent.parent as android.view.View
        val gravity = (bar.layoutParams as android.widget.FrameLayout.LayoutParams).gravity
        assertEquals(android.view.Gravity.TOP, gravity and android.view.Gravity.VERTICAL_GRAVITY_MASK)
        assertNotNull("Style is not told by colour alone", text.compoundDrawablesRelative[0])
        assertTrue(first.isEmpty())
        assertTrue(second.isEmpty())

        host.ui.cancelAll()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success(false)), first)
        assertEquals("Queued toasts are dropped too", listOf(NativeUIResult.Success(false)), second)
        assertInvalid { ToastRequest("x", offset = -1f).validate() }
    }

    @Test
    fun loadingSurvivesRecreationAndHides() {
        val host = TestHost()
        host.collect<Unit> { showLoading("Saving", callback = it) }
        val recreated = host.controller.recreate().get()
        host.ui.onActivityRecreated(recreated)
        host.idle()
        val dialog =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog()
        assertTrue(dialog.isShowing)
        assertEquals("Saving", dialog.findViewById<TextView>(R.id.nativeuikit_hud_message).text)
        host.ui.hideLoading()
        host.idle()
        assertTrue(!dialog.isShowing)
    }

    @Test
    fun loadingHasGraceMinimumTimeAndUpdatesInPlace() {
        val host = TestHost()
        host.collect<Unit> { showLoading("Saving", callback = it) }
        val dialog =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog()
        assertEquals("Invisible during the grace time", 0f, dialog.window!!.decorView.alpha)
        advance(300)
        host.collect<Unit> { showLoading("Uploading", callback = it) }
        assertTrue(
            "Same dialog, text updated in place",
            dialog ===
                org.robolectric.shadows.ShadowDialog
                    .getLatestDialog(),
        )
        assertEquals("Uploading", dialog.findViewById<TextView>(R.id.nativeuikit_hud_message).text)
        host.ui.hideLoading()
        host.idle()
        assertTrue("Stays the minimum time", dialog.isShowing)
        advance(500)
        assertTrue(!dialog.isShowing)

        host.collect<Unit> { showLoading("Quick", callback = it) }
        val quick =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog()
        host.ui.hideLoading()
        host.idle()
        assertTrue("Hidden within the grace time: never shown", !quick.isShowing)
    }

    @Test
    fun loadingTimesOutCancelsAndStepsAsideForModals() {
        val host = TestHost()
        val ends = mutableListOf<LoadingEnd>()
        host.collect<Unit> { showLoading("Busy", options = LoadingOptions(timeoutMs = 1000), onEnd = { e -> ends += e }, callback = it) }
        val hud =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog()
        advance(1000)
        assertEquals(listOf(LoadingEnd.TIMED_OUT), ends)
        assertTrue(!hud.isShowing)

        host.collect<Unit> { showLoading("Busy", options = LoadingOptions(cancellable = true), onEnd = { e -> ends += e }, callback = it) }
        val cancellable =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog() as androidx.appcompat.app.AlertDialog
        advance(300)
        host.collect<Int> {
            alert(
                io.github.thesua7.nativeuikit.model
                    .AlertRequest("Retry?"),
                callback = it,
            )
        }
        assertTrue("HUD steps aside under a modal", !cancellable.isShowing)
        host.ui.cancelAll()
        host.idle()

        host.collect<Unit> { showLoading("Busy", options = LoadingOptions(cancellable = true), onEnd = { e -> ends += e }, callback = it) }
        val again =
            org.robolectric.shadows.ShadowDialog
                .getLatestDialog() as androidx.appcompat.app.AlertDialog
        again.getButton(android.content.DialogInterface.BUTTON_NEGATIVE).performClick()
        host.idle()
        assertEquals(listOf(LoadingEnd.TIMED_OUT, LoadingEnd.CANCELLED), ends)
    }

    private fun advance(ms: Long) = shadowOf(android.os.Looper.getMainLooper()).idleFor(java.time.Duration.ofMillis(ms))

    @Test
    fun backgroundCallsFail() {
        val host = TestHost()
        host.controller.pause().stop()
        val results = host.collect<Boolean> { toast(ToastRequest("Hi"), callback = it) }
        assertEquals(NativeUIException.Code.APP_IN_BACKGROUND, (results.single() as NativeUIResult.Failure).error.code)
    }

    @Test
    fun hapticsMapToSystemConstants() {
        assertEquals(HapticFeedbackConstants.CONFIRM, Haptics.constant(Haptic.SUCCESS))
        assertEquals(HapticFeedbackConstants.REJECT, Haptics.constant(Haptic.ERROR))
        TestHost().ui.haptic(Haptic.LIGHT)
    }
}
