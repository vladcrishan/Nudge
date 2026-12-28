import XCTest
import AppKit
@testable import Nudge_Dev

final class StatusMenuTests: XCTestCase {

    private func titles(isTrusted: Bool) -> [String] {
        StatusMenu.items(isTrusted: isTrusted, isEnabled: true, launchesAtLogin: false, target: nil).map { $0.isSeparatorItem ? "-" : $0.title }
    }

    func testMenuItems() {
        XCTAssertEqual(titles(isTrusted: true), ["Enabled", "Launch at Login", "-", "Ignored Apps", "Menu Bar Icon", "-", "About Nudge", "Quit Nudge"])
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

    func testIconStyleSwitches() {
        defer { UserDefaults.standard.removeObject(forKey: "outlinedMenuBarIcon") }
        Preferences.outlinedMenuBarIcon = false
        let menu = StatusMenu()
        XCTAssertEqual(menu.statusItem.button?.image?.name(), "MenuBarIcon")
        let outlined = StatusMenu.iconItems(target: menu)[0]
        XCTAssertEqual(outlined.state, .off)
        XCTAssertTrue(NSApp.sendAction(outlined.action!, to: menu, from: outlined))
        XCTAssertTrue(Preferences.outlinedMenuBarIcon)
        XCTAssertEqual(menu.statusItem.button?.image?.name(), "MenuBarIconOutlined")
    }

    func testIgnoredAppsAreListedAndCanBeRemoved() throws {
        UserDefaults.standard.removeObject(forKey: "ignoredApps")
        defer { UserDefaults.standard.removeObject(forKey: "ignoredApps") }
        XCTAssertEqual(Preferences.ignoredApps, Set(Preferences.defaultIgnoredApps.keys))

        Preferences.ignoredApps = ["com.example.one", "com.example.two"]
        XCTAssertTrue(WindowManager.isIgnored(bundleID: "com.example.one", executable: nil))
        let menu = StatusMenu()
        let items = StatusMenu.ignoredAppItems(target: menu)
        XCTAssertEqual(items.map(\.title), ["com.example.one", "com.example.two", "Java Apps", "", "Add App…"])
        XCTAssertTrue(NSApp.sendAction(items[0].action!, to: menu, from: items[0]))
        XCTAssertEqual(Preferences.ignoredApps, ["com.example.two"])
        XCTAssertFalse(WindowManager.isIgnored(bundleID: "com.example.one", executable: nil))
    }

    func testMenuIsFilledWhenItOpens() {
        let statusMenu = StatusMenu()
        let menu = NSMenu()
        statusMenu.menuNeedsUpdate(menu)
        XCTAssertEqual(menu.items.last?.title, "Quit Nudge")
        XCTAssertTrue(menu.items.contains { $0.title == "Enabled" && $0.target === statusMenu })
    }
}
