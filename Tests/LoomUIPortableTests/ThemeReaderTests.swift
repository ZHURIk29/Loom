import Foundation
import LoomCore
@testable import LoomUI
import XCTest

final class ThemeReaderTests: XCTestCase {
    private func read(_ color: Value) -> Value {
        LoomThemeComponents.value(color) { ref in
            guard ref != .token("missing") else { return nil }
            return ref == .token("accent") ? [0.1, 0.2, 0.3, 1] : [1, 1, 1, 0.5]
        }
    }

    func testComponentsKeepTheShapeOfTheRequest() {
        let accent = Value.list([0.1, 0.2, 0.3, 1.0]), other = Value.list([1.0, 1.0, 1.0, 0.5])
        XCTAssertEqual(read("accent"), accent)
        XCTAssertEqual(read("missing"), .null)
        XCTAssertEqual(read(.null), .null)
        XCTAssertEqual(read(.list(["accent", "missing", "text", .null])), .list([accent, .null, other, .null]))
        XCTAssertEqual(read(.list([])), .list([]))
    }

    func testLongListsAreRejectedAsAWhole() {
        XCTAssertEqual(read(.list(Array(repeating: "accent", count: 64))).asList?.count, 64)
        XCTAssertEqual(read(.list(Array(repeating: "accent", count: 65))), .null)
    }

    func testListenersRunInOrderAndStopWhenCancelled() {
        let listeners = LoomThemeListeners()
        var log: [Int] = []
        let cancels = (0..<12).map { i in listeners.observe { log.append(i) } }
        listeners.notify()
        XCTAssertEqual(log, Array(0..<12))
        cancels[3]()
        cancels[3]()
        log = []
        listeners.notify()
        XCTAssertEqual(log, [0, 1, 2] + Array(4..<12))
        XCTAssertEqual(listeners.count, 11)
        cancels.forEach { $0() }
        XCTAssertTrue(listeners.isEmpty)
    }

    func testChangesDuringANotificationApplyAtOnce() {
        let listeners = LoomThemeListeners()
        var log: [String] = [], cancelSecond: (() -> Void)?, added: [() -> Void] = []
        _ = listeners.observe {
            log.append("first")
            cancelSecond?()
            added.append(listeners.observe { log.append("added") })
        }
        cancelSecond = listeners.observe { log.append("second") }
        _ = listeners.observe { log.append("third") }
        listeners.notify()
        XCTAssertEqual(log, ["first", "third"])
        log = []
        listeners.notify()
        XCTAssertEqual(log, ["first", "third", "added"])
    }
}
