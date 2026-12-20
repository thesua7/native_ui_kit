package io.github.thesua7.nativeuikit.presenters

import android.app.Activity
import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.AlertRequest
import io.github.thesua7.nativeuikit.model.CalendarDate
import io.github.thesua7.nativeuikit.model.ContextMenuRequest
import io.github.thesua7.nativeuikit.model.DatePickerRequest
import io.github.thesua7.nativeuikit.model.DateRange
import io.github.thesua7.nativeuikit.model.DateRangePickerRequest
import io.github.thesua7.nativeuikit.model.NativeUITheme
import io.github.thesua7.nativeuikit.model.ShareRequest
import io.github.thesua7.nativeuikit.model.TextInputRequest
import io.github.thesua7.nativeuikit.model.TimeOfDay
import io.github.thesua7.nativeuikit.model.TimePickerRequest
import io.github.thesua7.nativeuikit.ui.DialogHost

/** Where and how a presenter shows its UI. */
public class PresentationScope internal constructor(
    /** The activity to present from. */
    public val activity: Activity,
    /** Shows fragment-backed dialogs that survive recreation. */
    public val dialogs: DialogHost,
    /** The resolved theme for this call. */
    public val theme: NativeUITheme,
)

/** Shows one kind of modal UI and reports its result (`null` for cancel). */
public fun interface ModalPresenter<in Request, out Result> {
    /** Shows [request] and calls [done] exactly once when it closes. */
    public fun present(
        scope: PresentationScope,
        request: Request,
        done: (Result?) -> Unit,
    ): Dismissible
}

/** The presenter used for each component. Replace one to customize or fake it in tests. */
public data class Presenters(
    public val alert: ModalPresenter<AlertRequest, Int> = AlertPresenter(),
    public val actionSheet: ModalPresenter<ActionSheetRequest, Int> = ActionSheetPresenter(),
    public val textInput: ModalPresenter<TextInputRequest, String> = TextInputPresenter(),
    public val contextMenu: ModalPresenter<ContextMenuRequest, Int> = ContextMenuPresenter(),
    public val datePicker: ModalPresenter<DatePickerRequest, CalendarDate> = DatePickerPresenter(),
    public val timePicker: ModalPresenter<TimePickerRequest, TimeOfDay> = TimePickerPresenter(),
    public val dateRangePicker: ModalPresenter<DateRangePickerRequest, DateRange> = DateRangePickerPresenter(),
    public val share: ModalPresenter<ShareRequest, String> = SharePresenter(),
)
