import XCTest
import AppKit
@testable import Nudge_Dev

final class StatusMenuTests: XCTestCase {

    private let ready = SetupStatus(isTrusted: true, isDragOn: true, isEnabled: true)

    private func titles(_ status: SetupStatus) -> [String] {
        StatusMenu.items(status: status, launchesAtLogin: false, target: nil).map { $0.isSeparatorItem ? "-" : $0.title }
    }

    private func texts(_ view: NSView?) -> [String] {
        guard let view else { return [] }
        return [(view as? NSTextField)?.stringValue].compactMap { $0 } + view.subviews.flatMap(texts)
    }

    func testMenuItems() {
        XCTAssertEqual(titles(ready), ["Nudge", "-", "Status", "-", "Shortcuts", "-", "Enabled", "Launch at Login", "-", "Ignored Apps", "Menu Bar Icon", "-", "About Nudge", "Quit Nudge"])
    }

    func testSetupItemsOnlyShowWhileSomethingIsMissing() {
        let access = "Allow Accessibility Access…", drag = "Turn On Window Drag in Terminal…"
        XCTAssertEqual(titles(SetupStatus(isTrusted: false, isDragOn: false, isEnabled: true))[3...5], [access, drag, "-"])
        XCTAssertEqual(titles(SetupStatus(isTrusted: false, isDragOn: true, isEnabled: true))[3...4], [access, "-"])
        XCTAssertEqual(titles(SetupStatus(isTrusted: true, isDragOn: false, isEnabled: true))[3...4], [drag, "-"])
    }

    func testStatusTexts() {
        func shown(_ status: SetupStatus) -> [String] {
            let items = StatusMenu.items(status: status, launchesAtLogin: false, target: nil)
            return texts(items[0].view) + texts(items[2].view)
        }
        XCTAssertEqual(Set(shown(ready)), ["Nudge", "Ready", "Accessibility", "Allowed", "⌃⌘ Window Drag", "On"])
        XCTAssertEqual(Set(shown(SetupStatus(isTrusted: false, isDragOn: false, isEnabled: false))),
                       ["Nudge", "Setup needed", "Accessibility", "Not allowed", "⌃⌘ Window Drag", "Off"])
        XCTAssertEqual(SetupStatus(isTrusted: true, isDragOn: true, isEnabled: false).summary.text, "Off")
    }

    func testShortcuts() {
        func icons(_ view: NSView) -> [String] {
            [(view as? NSImageView)?.image?.accessibilityDescription].compactMap { $0 } + view.subviews.flatMap(icons)
        }
        let view = StatusViews.shortcuts()
        XCTAssertEqual(Set(texts(view)), ["Move Window", "Resize Window", "⌃⌘ +", "Drag"])
        XCTAssertEqual(icons(view), ["Left-click", "Right-click"])
    }

    func testCheckmarksFollowState() throws {
        let items = StatusMenu.items(status: SetupStatus(isTrusted: true, isDragOn: true, isEnabled: false), launchesAtLogin: true, target: nil)
        XCTAssertEqual(try XCTUnwrap(items.first { $0.title == "Enabled" }).state, .off)
        XCTAssertEqual(try XCTUnwrap(items.first { $0.title == "Launch at Login" }).state, .on)
    }

    /// Runs the script against a stand-in `defaults`, so the real setting isn't touched.
    func testTerminalScriptRunsTheCommand() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let fake = dir.appendingPathComponent("defaults")
        try "#!/bin/sh\necho \"ran: $*\"\n".write(to: fake, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: fake.path)

        let process = Process(), pipe = Pipe()
        process.executableURL = try NativeDrag.writeScript(to: dir)
        process.environment = ["PATH": dir.path]
        process.standardOutput = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0)
        XCTAssertTrue(output.contains("ran: write -g NSWindowShouldDragOnGesture -bool true"), output)
        XCTAssertTrue(output.contains("window drag is on"), output)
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
