#if canImport(UIKit)
/// The presenter used for each component. Replace one to customize or fake it in tests.
@MainActor
public struct Presenters {
    public var alert: AlertPresenting
    public var actionSheet: ActionSheetPresenting
    public var textInput: TextInputPresenting
    public var contextMenu: ContextMenuPresenting
    public var datePicker: DatePickerPresenting
    public var timePicker: TimePickerPresenting
    public var dateRangePicker: DateRangePickerPresenting
    public var share: SharePresenting

    /// Creates the default set of system presenters.
    public init(
        alert: AlertPresenting = AlertPresenter(),
        actionSheet: ActionSheetPresenting = ActionSheetPresenter(),
        textInput: TextInputPresenting = TextInputPresenter(),
        contextMenu: ContextMenuPresenting = ContextMenuPresenter(),
        datePicker: DatePickerPresenting = DatePickerPresenter(),
        timePicker: TimePickerPresenting = TimePickerPresenter(),
        dateRangePicker: DateRangePickerPresenting = DateRangePickerPresenter(),
        share: SharePresenting = SharePresenter()
    ) {
        self.alert = alert
        self.actionSheet = actionSheet
        self.textInput = textInput
        self.contextMenu = contextMenu
        self.datePicker = datePicker
        self.timePicker = timePicker
        self.dateRangePicker = dateRangePicker
        self.share = share
    }
}
#endif
