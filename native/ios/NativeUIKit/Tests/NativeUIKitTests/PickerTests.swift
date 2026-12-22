import XCTest
#if canImport(UIKit)
import SwiftUI
#endif
@testable import NativeUIKit

final class PickerModelTests: XCTestCase {
    func testCalendarDateValidityAndOrder() {
        XCTAssertTrue(CalendarDate(year: 2024, month: 2, day: 29).isValid)
        XCTAssertFalse(CalendarDate(year: 2025, month: 2, day: 29).isValid)
        XCTAssertFalse(CalendarDate(year: 2025, month: 13, day: 1).isValid)
        XCTAssertLessThan(CalendarDate(year: 2024, month: 12, day: 31), CalendarDate(year: 2025, month: 1, day: 2))
        let day = CalendarDate(year: 2026, month: 3, day: 14)
        XCTAssertEqual(day.date().map { CalendarDate($0) }, day)
    }

    func testPickerValidation() throws {
        let min = CalendarDate(year: 2026, month: 1, day: 1)
        let max = CalendarDate(year: 2026, month: 12, day: 31)
        try DatePickerRequest(initial: CalendarDate(year: 2026, month: 6, day: 1), minimum: min, maximum: max).validate()
        assertInvalid { try DatePickerRequest(minimum: max, maximum: min).validate() }
        assertInvalid { try DatePickerRequest(initial: CalendarDate(year: 2025, month: 1, day: 1), minimum: min).validate() }
        assertInvalid { try DatePickerRequest(initial: CalendarDate(year: 2026, month: 2, day: 30)).validate() }
        assertInvalid { try TimePickerRequest(initial: TimeOfDay(hour: 24, minute: 0)).validate() }
        assertInvalid { try DateRangePickerRequest(initial: DateRange(start: max, end: min)).validate() }
    }
}

#if canImport(UIKit)
import SwiftUI
import UIKit

@MainActor
final class PickerPresenterTests: XCTestCase {
    func testClampAndRange() {
        let min = CalendarDate(year: 2026, month: 1, day: 1)
        let max = CalendarDate(year: 2026, month: 1, day: 31)
        XCTAssertEqual(clamp(CalendarDate(year: 2025, month: 5, day: 5), min, max), min)
        XCTAssertEqual(clamp(CalendarDate(year: 2027, month: 5, day: 5), min, max), max)
        XCTAssertEqual(selectableRange(nil, nil).lowerBound, .distantPast)
    }

    func testTimeLocaleForcesHourCycle() {
        XCTAssertTrue(TimePickerPresenter.locale(use24Hour: true).identifier.hasSuffix("h23"))
        XCTAssertTrue(TimePickerPresenter.locale(use24Hour: false).identifier.hasSuffix("h12"))
        XCTAssertEqual(TimePickerPresenter.locale(use24Hour: nil), .current)
    }

    func testSwipeDismissCompletesWithNil() {
        let controller = PickerSheetController(Text("x"))
        var result: Int?? = .some(1)
        controller.onSwipeDismiss = { result = .some(nil) }
        let presentation = UIPresentationController(presentedViewController: controller, presenting: nil)
        controller.presentationControllerDidDismiss(presentation)
        XCTAssertEqual(result, .some(nil))
    }

    #if canImport(UIKit)
    @MainActor
    func testTimeLocaleKeywordAndDirtySheet() {
        let locale = TimePickerPresenter.locale(use24Hour: true)
        XCTAssertTrue(locale.identifier.hasSuffix("hours=h23"))
        XCTAssertEqual(locale.identifier.filter { $0 == "@" }.count, 1)

        let selection = Selection(Date(timeIntervalSince1970: 0))
        let controller = PickerSheetController(Text("x"))
        controller.watch(selection)
        selection.value = Date(timeIntervalSince1970: 0)
        XCTAssertFalse(controller.isModalInPresentation, "An equal write-back is not a change")
        selection.value = Date(timeIntervalSince1970: 86_400)
        XCTAssertTrue(controller.isModalInPresentation)
    }
    #endif
}
#endif
