import XCTest
import AppKit
@testable import Nudge_Dev

final class StatusMenuTests: XCTestCase {

    private func titles(isTrusted: Bool) -> [String] {
        StatusMenu.items(isTrusted: isTrusted, isEnabled: true, launchesAtLogin: false, target: nil).map { $0.isSeparatorItem ? "-" : $0.title }
    }

    func testMenuItems() {
        XCTAssertEqual(titles(isTrusted: true), ["Enabled", "Launch at Login", "Hide Menu Bar Icon", "-", "About Nudge", "Quit Nudge"])
    }

    func testAccessItemOnlyShowsWhileAccessIsMissing() {
        XCTAssertEqual(titles(isTrusted: false).prefix(2), ["Allow Accessibility Access…", "-"])
    }

    func testCheckmarksFollowState() {
        let items = StatusMenu.items(isTrusted: true, isEnabled: false, launchesAtLogin: true, target: nil)
        XCTAssertEqual(items[0].state, .off)
        XCTAssertEqual(items[1].state, .on)
    }

    func testIconFollowsPreferences() throws {
        defer {
            UserDefaults.standard.removeObject(forKey: "nudgeEnabled")
            UserDefaults.standard.removeObject(forKey: "showMenuBarIcon")
        }
        Preferences.isEnabled = true
        Preferences.showMenuBarIcon = true
        let menu = StatusMenu()
        let button = try XCTUnwrap(menu.statusItem.button)
        XCTAssertEqual(button.image?.isTemplate, true, "the icon asset loads")
        XCTAssertTrue(menu.statusItem.isVisible)
        XCTAssertFalse(button.appearsDisabled)

        Preferences.isEnabled = false
        Preferences.showMenuBarIcon = false
        menu.update()
        XCTAssertFalse(menu.statusItem.isVisible)
        XCTAssertTrue(button.appearsDisabled)
    }

    func testMenuIsFilledWhenItOpens() {
        let statusMenu = StatusMenu()
        let menu = NSMenu()
        statusMenu.menuNeedsUpdate(menu)
        XCTAssertEqual(menu.items.last?.title, "Quit Nudge")
        XCTAssertTrue(menu.items.contains { $0.title == "Enabled" && $0.target === statusMenu })
    }
}
