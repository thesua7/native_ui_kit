package io.github.thesua7.nativeuikit

import android.app.Activity
import android.view.View
import com.google.android.material.datepicker.MaterialDatePicker
import com.google.android.material.timepicker.MaterialTimePicker
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.NativeUIResult
import io.github.thesua7.nativeuikit.model.CalendarDate
import io.github.thesua7.nativeuikit.model.DatePickerRequest
import io.github.thesua7.nativeuikit.model.DateRange
import io.github.thesua7.nativeuikit.model.DateRangePickerRequest
import io.github.thesua7.nativeuikit.model.TimeOfDay
import io.github.thesua7.nativeuikit.model.TimePickerRequest
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PickerTest {
    private val day = CalendarDate(2026, 3, 14)

    private fun TestHost.confirm() {
        val fragment =
            controller
                .get()
                .supportFragmentManager.fragments
                .last()
        val dialog = (fragment as androidx.fragment.app.DialogFragment).requireDialog()
        dialog.findViewById<View>(com.google.android.material.R.id.confirm_button)?.performClick()
            ?: dialog.findViewById<View>(com.google.android.material.R.id.material_timepicker_ok_button).performClick()
        idle()
    }

    @Test
    fun datePickerReturnsSelectedDayOnNonMaterialHost() {
        val host = TestHost()
        val request = DatePickerRequest("Birthday", initial = day, minimum = CalendarDate(2026, 1, 1))
        val results = host.collect<CalendarDate> { datePicker(request, callback = it) }
        assert(
            host.controller
                .get()
                .supportFragmentManager.fragments
                .last() is MaterialDatePicker<*>,
        )
        host.confirm()
        assertEquals(listOf(NativeUIResult.Success(day)), results)
    }

    @Test
    fun datePickerSurvivesRotation() {
        val host = TestHost()
        val results = host.collect<CalendarDate> { datePicker(DatePickerRequest(initial = day), callback = it) }
        val recreated = host.controller.recreate()
        host.ui.onActivityRecreated(recreated.get())
        host.idle()
        host.confirm()
        assertEquals(listOf(NativeUIResult.Success(day)), results)
    }

    @Test
    fun timePickerReturnsTime() {
        val host = TestHost()
        val results = host.collect<TimeOfDay> { timePicker(TimePickerRequest(initial = TimeOfDay(9, 30), use24Hour = true), callback = it) }
        assert(
            host.controller
                .get()
                .supportFragmentManager.fragments
                .last() is MaterialTimePicker,
        )
        host.confirm()
        assertEquals(listOf(NativeUIResult.Success(TimeOfDay(9, 30))), results)
    }

    @Test
    fun rangePickerReturnsRange() {
        val host = TestHost()
        val range = DateRange(day, CalendarDate(2026, 3, 20))
        val results = host.collect<DateRange> { dateRangePicker(DateRangePickerRequest(initial = range), callback = it) }
        host.confirm()
        assertEquals(listOf(NativeUIResult.Success(range)), results)
    }

    @Test
    fun cancelReturnsNull() {
        val host = TestHost()
        val results = host.collect<CalendarDate> { datePicker(DatePickerRequest(), callback = it) }
        host.ui.cancelAll()
        host.idle()
        assertEquals(listOf(NativeUIResult.Success<CalendarDate>(null)), results)
    }

    @Test
    fun plainActivityIsUnsupported() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val ui = NativeUI(WeakActivityProvider().apply { attach(activity) })
        var result: NativeUIResult<CalendarDate>? = null
        ui.datePicker(DatePickerRequest()) { result = it }
        assertEquals(NativeUIException.Code.UNSUPPORTED, (result as NativeUIResult.Failure).error.code)
    }
}
