import XCTest
import AppKit
@testable import Nudge_Dev

final class CursorManagerTests: XCTestCase {

    func testObserverPrefixShowsOpenHand() {
        var s = GestureObserverState()
        XCTAssertEqual(s.cursorState, .idle)
        s.flagsChanged(prefixHeld: true)
        XCTAssertEqual(s.cursorState, .grab)
        s.flagsChanged(prefixHeld: false)
        XCTAssertEqual(s.cursorState, .idle)
    }

    func testObserverPrefixDragShowsClosedHandUntilMouseUp() {
        var s = GestureObserverState()
        s.flagsChanged(prefixHeld: true)
        s.leftMouseDown()
        XCTAssertEqual(s.cursorState, .grabbing)
        // Releasing the keys mid-drag keeps the closed hand: the native drag continues.
        s.flagsChanged(prefixHeld: false)
        XCTAssertEqual(s.cursorState, .grabbing)
        s.leftMouseUp()
        XCTAssertEqual(s.cursorState, .idle)
    }

    func testPlainClickDoesNotGrab() {
        var s = GestureObserverState()
        s.leftMouseDown()
        XCTAssertEqual(s.cursorState, .idle)
    }

    func testKeyPressWithPrefixCancelsOpenHand() {
        var s = GestureObserverState()
        s.flagsChanged(prefixHeld: true)
        s.keyDown()
        XCTAssertEqual(s.cursorState, .idle)
    }

    func testResizeCursorLastsUntilTheResizeEnds() {
        var s = GestureObserverState()
        s.flagsChanged(prefixHeld: true)
        s.resizing = true
        XCTAssertEqual(s.cursorState, .resize)
        s.flagsChanged(prefixHeld: false)
        XCTAssertEqual(s.cursorState, .resize, "releasing the keys first doesn't end it")
        s.resizing = false
        XCTAssertEqual(s.cursorState, .idle)
    }

    func testNativeDragPrefixIsExactlyControlCommand() {
        XCTAssertTrue(CursorManager.isNativeDragPrefix([.control, .command]))
        XCTAssertTrue(CursorManager.isNativeDragPrefix([.control, .command, .capsLock]))
        XCTAssertFalse(CursorManager.isNativeDragPrefix([.command]))
        XCTAssertFalse(CursorManager.isNativeDragPrefix([.control, .command, .shift]))
        XCTAssertFalse(CursorManager.isNativeDragPrefix([.control, .option]))
    }

    func testOverlayPutsHotSpotUnderPointer() {
        // 32x32 image, hot spot 15,16 from the top-left; pointer at (100, 200) in AppKit coordinates.
        let origin = CursorOverlayWindow.origin(for: NSPoint(x: 100, y: 200), hotSpot: NSPoint(x: 15, y: 16), size: NSSize(width: 32, height: 32))
        XCTAssertEqual(origin, NSPoint(x: 85, y: 184))
    }

    func testOpenHandOnlyOverAWindow() {
        var s = GestureObserverState()
        s.flagsChanged(prefixHeld: true)
        s.pointerMoved(overWindow: false)
        XCTAssertEqual(s.cursorState, .idle)
        s.leftMouseDown()
        XCTAssertEqual(s.cursorState, .idle, "a click on the desktop doesn't start a drag")
        s.leftMouseUp()
        s.pointerMoved(overWindow: true)
        XCTAssertEqual(s.cursorState, .grab)
        s.leftMouseDown()
        s.pointerMoved(overWindow: false)
        XCTAssertEqual(s.cursorState, .grabbing, "a drag keeps the closed hand even off the window")
    }

    func testHitTestSkipsOwnOverlayDockAndMenuBar() {
        let own: pid_t = 1, dock: pid_t = 2, app: pid_t = 3, back: pid_t = 4
        let screen = CGRect(x: 0, y: 0, width: 2560, height: 1440)
        let win = CGRect(x: 100, y: 100, width: 800, height: 600)
        let entries: [WindowManager.Entry] = [
            (own, Int(CGWindowLevelForKey(.cursorWindow)), 1, CGRect(x: 490, y: 290, width: 32, height: 32)),
            (dock, Int(CGWindowLevelForKey(.dockWindow)), 1, screen),
            (dock, Int(CGWindowLevelForKey(.mainMenuWindow)), 1, CGRect(x: 0, y: 0, width: 2560, height: 30)),
            (app, 0, 1, win),
            (back, 0, 1, screen),
        ]
        XCTAssertEqual(WindowManager.topWindow(entries, at: CGPoint(x: 500, y: 300), ownPID: own)?.pid, app)
        XCTAssertEqual(WindowManager.topWindow(entries, at: CGPoint(x: 50, y: 50), ownPID: own)?.pid, back)
        XCTAssertNil(WindowManager.topWindow(Array(entries.prefix(3)), at: CGPoint(x: 500, y: 300), ownPID: own), "desktop only")
    }

    func testIgnoredAppsMatchBundleOrExecutable() {
        XCTAssertTrue(WindowManager.isIgnored(bundleID: "com.pointum.hazeover", executable: "HazeOver"))
        XCTAssertTrue(WindowManager.isIgnored(bundleID: nil, executable: "Java"))
        XCTAssertFalse(WindowManager.isIgnored(bundleID: "com.apple.finder", executable: "Finder"))
        XCTAssertFalse(WindowManager.isIgnored(bundleID: nil, executable: nil))
    }

    /// Counts hides like the window server: the count stops at zero, and an app switch can show the
    /// cursor (`forcedVisible`) while the hides still count.
    private final class FakeWindowServer {
        var hides = 0
        var forcedVisible = false
        var isVisible: Bool { forcedVisible || hides == 0 }

        func makeHider() -> SystemCursorHider {
            var hider = SystemCursorHider()
            hider.hideCursor = { self.hides += 1; self.forcedVisible = false; return true }
            hider.showCursor = { self.hides = max(0, self.hides - 1) }
            hider.isVisible = { self.isVisible }
            return hider
        }
    }

    func testNoHideIsLeftOverWhenAppSwitchesShowTheCursorMidGesture() {
        let server = FakeWindowServer()
        var hider = server.makeHider()
        hider.hide()
        for _ in 0..<3 {
            server.forcedVisible = true
            XCTAssertTrue(hider.rehideIfVisible())
            XCTAssertFalse(server.isVisible)
        }
        server.forcedVisible = true // visible at the moment the gesture ends
        hider.show()
        server.forcedVisible = false // the next app or Space switch
        XCTAssertEqual(server.hides, 0)
        XCTAssertTrue(server.isVisible)
    }

    func testLeftoverIsReleasedOnlyWhenNoHideIsWanted() {
        let server = FakeWindowServer()
        var hider = server.makeHider()
        hider.hide()
        hider.releaseLeftover()
        XCTAssertFalse(server.isVisible, "an active gesture keeps its hide")
        hider.show()
        server.hides = 1
        hider.releaseLeftover()
        XCTAssertTrue(server.isVisible)
        hider.releaseLeftover()
        XCTAssertEqual(server.hides, 0)
    }
}
