package io.github.thesua7.nativeuikit.presenters

import android.text.format.DateFormat
import androidx.core.os.bundleOf
import androidx.core.util.Pair
import com.google.android.material.datepicker.CalendarConstraints
import com.google.android.material.datepicker.CompositeDateValidator
import com.google.android.material.datepicker.DateValidatorPointBackward
import com.google.android.material.datepicker.DateValidatorPointForward
import com.google.android.material.datepicker.MaterialDatePicker
import com.google.android.material.timepicker.MaterialTimePicker
import com.google.android.material.timepicker.TimeFormat
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.CalendarDate
import io.github.thesua7.nativeuikit.model.DatePickerRequest
import io.github.thesua7.nativeuikit.model.DateRange
import io.github.thesua7.nativeuikit.model.DateRangePickerRequest
import io.github.thesua7.nativeuikit.model.TimeOfDay
import io.github.thesua7.nativeuikit.model.TimePickerRequest
import java.util.Calendar

private const val START = "start"
private const val END = "end"
private const val HOUR = "hour"
private const val MINUTE = "minute"

/** Shows `MaterialDatePicker.Builder.datePicker()`. Requires a FragmentActivity. */
public class DatePickerPresenter : ModalPresenter<DatePickerRequest, CalendarDate> {
    override fun present(
        scope: PresentationScope,
        request: DatePickerRequest,
        done: (CalendarDate?) -> Unit,
    ): Dismissible {
        val initial = clamp(request.initial ?: CalendarDate.today(), request.minimum, request.maximum)
        return scope.showTracked(
            build = {
                MaterialDatePicker.Builder
                    .datePicker()
                    .setSelection(initial.toUtcMillis())
                    .setCalendarConstraints(constraints(request.minimum, request.maximum, initial))
                    .setTheme(PickerThemes.calendar(scope.activity, fullscreen = false))
                    .apply { request.title?.let(::setTitleText) }
                    .build()
            },
            bind = { picker, complete ->
                picker.addOnPositiveButtonClickListener { complete(bundleOf(START to it)) }
                picker.addOnNegativeButtonClickListener { complete(null) }
                picker.addOnCancelListener { complete(null) }
            },
            onResult = { done(it?.let { bundle -> CalendarDate.fromUtcMillis(bundle.getLong(START)) }) },
        )
    }
}

/** Shows `MaterialDatePicker.Builder.dateRangePicker()`. Requires a FragmentActivity. */
public class DateRangePickerPresenter : ModalPresenter<DateRangePickerRequest, DateRange> {
    override fun present(
        scope: PresentationScope,
        request: DateRangePickerRequest,
        done: (DateRange?) -> Unit,
    ): Dismissible {
        val openAt = clamp(request.initial?.start ?: CalendarDate.today(), request.minimum, request.maximum)
        return scope.showTracked(
            build = {
                MaterialDatePicker.Builder
                    .dateRangePicker()
                    .setCalendarConstraints(constraints(request.minimum, request.maximum, openAt))
                    .setTheme(PickerThemes.calendar(scope.activity, fullscreen = true))
                    .apply {
                        request.initial?.let { setSelection(Pair(it.start.toUtcMillis(), it.end.toUtcMillis())) }
                        request.title?.let(::setTitleText)
                    }.build()
            },
            bind = { picker, complete ->
                picker.addOnPositiveButtonClickListener { range ->
                    val start = range.first
                    val end = range.second
                    complete(if (start != null && end != null) bundleOf(START to start, END to end) else null)
                }
                picker.addOnNegativeButtonClickListener { complete(null) }
                picker.addOnCancelListener { complete(null) }
            },
            onResult = { bundle ->
                done(
                    bundle?.let {
                        DateRange(CalendarDate.fromUtcMillis(it.getLong(START)), CalendarDate.fromUtcMillis(it.getLong(END)))
                    },
                )
            },
        )
    }
}

/** Shows `MaterialTimePicker`. Requires a FragmentActivity. */
public class TimePickerPresenter : ModalPresenter<TimePickerRequest, TimeOfDay> {
    override fun present(
        scope: PresentationScope,
        request: TimePickerRequest,
        done: (TimeOfDay?) -> Unit,
    ): Dismissible {
        val now = Calendar.getInstance()
        val initial = request.initial ?: TimeOfDay(now.get(Calendar.HOUR_OF_DAY), now.get(Calendar.MINUTE))
        val use24Hour = request.use24Hour ?: DateFormat.is24HourFormat(scope.activity)
        return scope.showTracked(
            build = {
                MaterialTimePicker
                    .Builder()
                    .setTimeFormat(if (use24Hour) TimeFormat.CLOCK_24H else TimeFormat.CLOCK_12H)
                    .setHour(initial.hour)
                    .setMinute(initial.minute)
                    .setTheme(PickerThemes.time(scope.activity))
                    .apply { request.title?.let(::setTitleText) }
                    .build()
            },
            bind = { picker, complete ->
                picker.addOnPositiveButtonClickListener { complete(bundleOf(HOUR to picker.hour, MINUTE to picker.minute)) }
                picker.addOnNegativeButtonClickListener { complete(null) }
                picker.addOnCancelListener { complete(null) }
            },
            onResult = { done(it?.let { bundle -> TimeOfDay(bundle.getInt(HOUR), bundle.getInt(MINUTE)) }) },
        )
    }
}

private fun clamp(
    date: CalendarDate,
    minimum: CalendarDate?,
    maximum: CalendarDate?,
): CalendarDate =
    when {
        minimum != null && date < minimum -> minimum
        maximum != null && date > maximum -> maximum
        else -> date
    }

private fun constraints(
    minimum: CalendarDate?,
    maximum: CalendarDate?,
    openAt: CalendarDate,
): CalendarConstraints {
    val validators =
        listOfNotNull(
            minimum?.let { DateValidatorPointForward.from(it.toUtcMillis()) },
            maximum?.let { DateValidatorPointBackward.before(it.toUtcMillis()) },
        )
    return CalendarConstraints
        .Builder()
        .apply {
            minimum?.let { setStart(it.toUtcMillis()) }
            maximum?.let { setEnd(it.toUtcMillis()) }
            setOpenAt(openAt.toUtcMillis())
            if (validators.isNotEmpty()) setValidator(CompositeDateValidator.allOf(validators))
        }.build()
}
