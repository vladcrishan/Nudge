import AppKit
import ApplicationServices
import ServiceManagement
import UniformTypeIdentifiers

/// The menu bar icon and its menu. The menu is rebuilt each time it opens, so its checkmarks are always current.
final class StatusMenu: NSObject, NSMenuDelegate {
  let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

  override init() {
    super.init()
    let menu = NSMenu()
    menu.delegate = self
    statusItem.menu = menu
    update()
  }

  func update() {
    statusItem.isVisible = Preferences.showMenuBarIcon
    statusItem.button?.image = Self.icon(outlined: Preferences.outlinedMenuBarIcon)
    statusItem.button?.appearsDisabled = !Preferences.isEnabled
  }

  private static func icon(outlined: Bool) -> NSImage? {
    let icon = NSImage(named: outlined ? "MenuBarIconOutlined" : "MenuBarIcon")
    icon?.isTemplate = true
    icon?.accessibilityDescription = "Nudge"
    return icon
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.items = Self.items(
      status: .current,
      launchesAtLogin: SMAppService.mainApp.status == .enabled,
      target: self)
  }

  static func items(status: SetupStatus, launchesAtLogin: Bool, target: StatusMenu?) -> [NSMenuItem] {
    func item(_ title: String, _ action: Selector, checked: Bool = false) -> NSMenuItem {
      let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
      item.target = target
      item.state = checked ? .on : .off
      return item
    }
    func info(_ title: String, _ view: NSView) -> NSMenuItem {
      let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
      item.view = view
      return item
    }
    var items = [info("Nudge", StatusViews.header(status)), .separator(), info("Status", StatusViews.details(status))]
    if !status.isTrusted { items.append(item("Allow Accessibility Access…", #selector(requestAccess))) }
    if !status.isDragOn { items.append(item("Turn On Window Drag in Terminal…", #selector(turnOnDrag))) }
    items += [.separator(), info("Shortcuts", StatusViews.shortcuts()), .separator()]
    let quit = NSMenuItem(title: "Quit Nudge", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    items += [
      item("Enabled", #selector(toggleEnabled), checked: status.isEnabled),
      item("Launch at Login", #selector(toggleLaunchAtLogin), checked: launchesAtLogin),
      .separator(),
      submenu("Ignored Apps", ignoredAppItems(target: target)),
      submenu("Menu Bar Icon", iconItems(target: target)),
      .separator(),
      item("About Nudge", #selector(showAbout)),
      quit,
    ]
    return items
  }

  private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
    let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
    item.submenu = NSMenu(title: title)
    item.submenu?.items = items
    return item
  }

  static func iconItems(target: StatusMenu?) -> [NSMenuItem] {
    let styles = [("Outlined", true), ("Filled", false)].map { title, outlined in
      let item = NSMenuItem(title: title, action: #selector(setIconStyle), keyEquivalent: "")
      item.target = target
      item.image = icon(outlined: outlined)
      item.representedObject = outlined
      item.state = outlined == Preferences.outlinedMenuBarIcon ? .on : .off
      return item
    }
    let hide = NSMenuItem(title: "Hide Icon…", action: #selector(hideIcon), keyEquivalent: "")
    hide.target = target
    return styles + [.separator(), hide]
  }

  static func ignoredAppItems(target: StatusMenu?) -> [NSMenuItem] {
    let apps = Preferences.ignoredApps.map { id -> NSMenuItem in
      let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
      let name = url.map { FileManager.default.displayName(atPath: $0.path) } ?? Preferences.defaultIgnoredApps[id] ?? id
      let item = NSMenuItem(title: name, action: #selector(stopIgnoring), keyEquivalent: "")
      item.target = target
      item.representedObject = id
      item.state = .on
      item.toolTip = "Click to stop ignoring \(name)"
      if let url {
        let image = NSWorkspace.shared.icon(forFile: url.path)
        image.size = NSSize(width: 16, height: 16)
        item.image = image
      }
      return item
    }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    // Matched by executable name, not by app, so it can't be edited here.
    let java = NSMenuItem(title: "Java Apps", action: nil, keyEquivalent: "")
    java.state = .on
    java.toolTip = "Always ignored: Minecraft Java Edition runs as plain Java"
    let add = NSMenuItem(title: "Add App…", action: #selector(addIgnoredApp), keyEquivalent: "")
    add.target = target
    return apps + [java, .separator(), add]
  }

  // MARK: - Actions

  @objc private func setIconStyle(_ sender: NSMenuItem) {
    Preferences.outlinedMenuBarIcon = sender.representedObject as? Bool ?? true
    update()
  }

  @objc private func stopIgnoring(_ sender: NSMenuItem) {
    guard let id = sender.representedObject as? String else { return }
    Preferences.ignoredApps.remove(id)
  }

  @objc private func addIgnoredApp() {
    let panel = NSOpenPanel()
    panel.message = "Choose apps that shouldn't show the hand cursor or be resized."
    panel.prompt = "Ignore"
    panel.allowsMultipleSelection = true
    panel.allowedContentTypes = [.application]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    NSApp.activate(ignoringOtherApps: true)
    guard panel.runModal() == .OK else { return }
    Preferences.ignoredApps.formUnion(panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier })
  }

  @objc private func requestAccess() {
    let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
  }

  @objc private func turnOnDrag() {
    NativeDrag.turnOnInTerminal()
  }

  @objc private func toggleEnabled() {
    Preferences.isEnabled.toggle()
    CursorManager.shared.reset()
    update()
  }

  @objc private func toggleLaunchAtLogin() {
    let service = SMAppService.mainApp
    do {
      if service.status == .enabled {
        try service.unregister()
      } else {
        try service.register()
      }
    } catch {
      NSApp.activate(ignoringOtherApps: true)
      NSAlert(error: error).runModal()
    }
    // Turned off by the user in System Settings: only they can allow it again.
    if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
  }

  @objc private func hideIcon() {
    let alert = NSAlert()
    alert.messageText = "Hide the menu bar icon?"
    alert.informativeText = "Nudge keeps running. To show the icon again, open Nudge from Applications."
    alert.addButton(withTitle: "Hide Icon")
    alert.addButton(withTitle: "Cancel")
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertFirstButtonReturn else { return }
    Preferences.showMenuBarIcon = false
    update()
  }

  @objc private func showAbout() {
    NSApp.activate(ignoringOtherApps: true)
    NSApp.orderFrontStandardAboutPanel(options: [
      .version: "",
      .credits: NSAttributedString(
        string: "Based on SwiftShift by Pablo Varela (MIT License)",
        attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .foregroundColor: NSColor.secondaryLabelColor]),
    ])
  }
}
