import XCTest
@testable import Nudge_Dev

final class ResizeGestureTests: XCTestCase {

    func testDragResizesAndKeepsThePressFromTheApp() {
        var p = ResizePress()
        XCTAssertEqual(p.down(at: CGPoint(x: 100, y: 100), canResize: true), .swallow)
        XCTAssertEqual(p.dragged(to: CGPoint(x: 102, y: 102)), .pass, "still within a click")
        XCTAssertEqual(p.dragged(to: CGPoint(x: 110, y: 100)), .begin)
        XCTAssertEqual(p.dragged(to: CGPoint(x: 120, y: 100)), .pass, "begins once")
        XCTAssertEqual(p.up(), .finish)
        XCTAssertEqual(p.up(), .pass, "back to normal afterwards")
    }

    func testRightClickWithoutADragStillReachesTheApp() {
        var p = ResizePress()
        XCTAssertEqual(p.down(at: .zero, canResize: true), .swallow)
        XCTAssertEqual(p.up(), .replayClick)
    }

    func testOtherRightPressesAreLeftAlone() {
        var p = ResizePress()
        XCTAssertEqual(p.down(at: .zero, canResize: false), .pass)
        XCTAssertEqual(p.dragged(to: CGPoint(x: 50, y: 50)), .pass)
        XCTAssertEqual(p.up(), .pass)
    }

    func testSizeFollowsThePointer() {
        let initial = CGSize(width: 800, height: 600), start = CGPoint(x: 300, y: 300)
        XCTAssertEqual(WindowResizer.size(from: initial, start: start, to: CGPoint(x: 350, y: 280)), CGSize(width: 850, height: 580))
        XCTAssertEqual(WindowResizer.size(from: initial, start: start, to: CGPoint(x: -900, y: -900)), CGSize(width: 1, height: 1))
    }

    func testPicksTheMatchingWindowOfAnApp() {
        let big = CGRect(x: 0, y: 0, width: 1000, height: 800), small = CGRect(x: 100, y: 100, width: 300, height: 200)
        let point = CGPoint(x: 150, y: 150)
        XCTAssertEqual(WindowResizer.index(of: small, in: [big, nil, small], at: point), 2)
        XCTAssertEqual(WindowResizer.index(of: CGRect(x: 90, y: 90, width: 320, height: 220), in: [nil, big], at: point), 1)
        XCTAssertNil(WindowResizer.index(of: small, in: [nil], at: point))
    }

    /// Resizes a window of the test app itself: Accessibility needs no permission within one process,
    /// but then runs on the calling thread, so this uses the main queue.
    func testResizesARealWindowFromItsBottomRightCorner() throws {
        let window = NSWindow(contentRect: NSRect(x: 200, y: 300, width: 300, height: 200), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.orderFrontRegardless()
        defer { window.close() }
        let before = window.frame
        let screenHeight = try XCTUnwrap(NSScreen.screens.first).frame.height
        let bounds = CGRect(x: before.minX, y: screenHeight - before.maxY, width: before.width, height: before.height)
        let start = CGPoint(x: bounds.midX, y: bounds.midY)

        var failed = false
        let resizer = WindowResizer(pid: getpid(), bounds: bounds, start: start, queue: .main) { _ in failed = true }
        resizer.pointerMoved(to: CGPoint(x: start.x + 80, y: start.y + 50))
        resizer.finish()
        let deadline = Date(timeIntervalSinceNow: 3)
        while !failed, window.frame.size == before.size, Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        }

        XCTAssertFalse(failed)
        XCTAssertEqual(window.frame.width, before.width + 80, accuracy: 1)
        XCTAssertEqual(window.frame.height, before.height + 50, accuracy: 1)
        XCTAssertEqual(window.frame.minX, before.minX, accuracy: 1, "the top-left corner stays put")
        XCTAssertEqual(window.frame.maxY, before.maxY, accuracy: 1)
    }
}
