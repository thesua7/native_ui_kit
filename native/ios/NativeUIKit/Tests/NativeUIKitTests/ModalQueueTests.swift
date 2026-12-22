import XCTest
@testable import NativeUIKit

@MainActor
final class ModalQueueTests: XCTestCase {
    private final class Handle: Dismissible {
        var dismissed = false
        func dismiss() { dismissed = true }
    }

    func testQueuePolicyShowsOneAtATime() throws {
        let queue = ModalQueue()
        var finishers: [() -> Void] = []
        var started: [Int] = []
        for id in 0..<3 {
            try queue.submit(policy: .queue, start: { finish in
                started.append(id)
                finishers.append(finish)
                return Handle()
            }, cancel: {})
        }
        XCTAssertEqual(started, [0])
        XCTAssertEqual(queue.pendingCount, 2)
        finishers[0]()
        XCTAssertEqual(started, [0, 1])
        finishers[1]()
        finishers[2]()
        XCTAssertFalse(queue.isBusy)
    }

    func testRejectPolicyThrowsBusy() throws {
        let queue = ModalQueue()
        try queue.submit(policy: .reject, start: { _ in Handle() }, cancel: {})
        XCTAssertThrowsError(try queue.submit(policy: .reject, start: { _ in Handle() }, cancel: {})) {
            XCTAssertEqual(($0 as? NativeUIError)?.code, .busy)
        }
    }

    func testReplacePolicyDismissesAndCancelsActive() throws {
        let queue = ModalQueue()
        let first = Handle()
        var cancelled = false
        try queue.submit(policy: .replace, start: { _ in first }, cancel: { cancelled = true })
        var secondStarted = false
        try queue.submit(policy: .replace, start: { _ in secondStarted = true; return Handle() }, cancel: {})
        XCTAssertTrue(first.dismissed)
        XCTAssertTrue(cancelled)
        XCTAssertTrue(secondStarted)
    }

    func testCancelAllCancelsActiveAndPending() throws {
        let queue = ModalQueue()
        var cancels = 0
        try queue.submit(policy: .queue, start: { _ in Handle() }, cancel: { cancels += 1 })
        try queue.submit(policy: .queue, start: { _ in Handle() }, cancel: { cancels += 1 })
        queue.cancelAll()
        XCTAssertEqual(cancels, 2)
        XCTAssertFalse(queue.isBusy)
        XCTAssertEqual(queue.pendingCount, 0)
    }

    func testStartReturningNilAdvancesQueue() throws {
        let queue = ModalQueue()
        try queue.submit(policy: .queue, start: { _ in nil }, cancel: {})
        XCTAssertFalse(queue.isBusy)
    }

    func testLateFinishFromReplacedEntryIsIgnored() throws {
        let queue = ModalQueue()
        var firstFinish: (() -> Void)?
        try queue.submit(policy: .replace, start: { finish in firstFinish = finish; return Handle() }, cancel: {})
        try queue.submit(policy: .replace, start: { _ in Handle() }, cancel: {})
        firstFinish?()
        XCTAssertTrue(queue.isBusy)
    }

    func testTicketCancelsQueuedAndActiveRequestsAlone() throws {
        let queue = ModalQueue()
        var started: [Int] = []
        var cancelled: [Int] = []
        let handles = (0..<3).map { _ in Handle() }
        var tickets: [Cancellable] = []
        for id in 0..<3 {
            tickets.append(try queue.submit(policy: .queue, start: { _ in
                started.append(id)
                return handles[id]
            }, cancel: { cancelled.append(id) }))
        }
        tickets[1].cancel()
        XCTAssertEqual(cancelled, [1])
        XCTAssertEqual(queue.pendingCount, 1)
        tickets[0].cancel()
        XCTAssertTrue(handles[0].dismissed)
        XCTAssertEqual(cancelled, [1, 0])
        XCTAssertEqual(started, [0, 2])
        tickets[0].cancel()
        XCTAssertEqual(cancelled, [1, 0])
    }
}
