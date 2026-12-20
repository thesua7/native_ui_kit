package io.github.thesua7.nativeuikit

import android.os.Looper
import androidx.fragment.app.FragmentActivity
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider
import org.robolectric.Robolectric
import org.robolectric.Shadows.shadowOf

/** Starts a resumed FragmentActivity with a NativeUI bound to it. */
class TestHost {
    val controller = Robolectric.buildActivity(FragmentActivity::class.java).setup()
    val ui = NativeUI(WeakActivityProvider().apply { attach(controller.get()) })

    fun idle() = shadowOf(Looper.getMainLooper()).idle()

    fun <T> collect(start: NativeUI.((NativeUIResult<T>) -> Unit) -> Unit): MutableList<NativeUIResult<T>> {
        val results = mutableListOf<NativeUIResult<T>>()
        ui.start { results += it }
        idle()
        return results
    }
}
