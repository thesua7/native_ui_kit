package io.github.thesua7.nativeuikit

import android.content.Intent
import android.net.Uri
import android.view.HapticFeedbackConstants
import android.widget.TextView
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.feedback.Haptics
import io.github.thesua7.nativeuikit.model.Haptic
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.model.ToastRequest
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
        assertEquals(listOf(NativeUIResult.Success<String>(null)), results)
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
