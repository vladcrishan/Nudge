import AppKit
import ApplicationServices
import ServiceManagement

/// The menu bar icon and its menu. The menu is rebuilt each time it opens, so its checkmarks are always current.
final class StatusMenu: NSObject, NSMenuDelegate {
  let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

  override init() {
    super.init()
    let icon = NSImage(named: "MenuBarIconOutlined")
    icon?.isTemplate = true
    icon?.accessibilityDescription = "Nudge"
    statusItem.button?.image = icon
    let menu = NSMenu()
    menu.delegate = self
    statusItem.menu = menu
    update()
  }

  func update() {
    statusItem.isVisible = Preferences.showMenuBarIcon
    statusItem.button?.appearsDisabled = !Preferences.isEnabled
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.items = Self.items(
      isTrusted: AXIsProcessTrusted(),
      isEnabled: Preferences.isEnabled,
      launchesAtLogin: SMAppService.mainApp.status == .enabled,
      target: self)
  }

  static func items(isTrusted: Bool, isEnabled: Bool, launchesAtLogin: Bool, target: StatusMenu?) -> [NSMenuItem] {
    func item(_ title: String, _ action: Selector, checked: Bool = false) -> NSMenuItem {
      let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
      item.target = target
      item.state = checked ? .on : .off
      return item
    }
    var items: [NSMenuItem] = []
    if !isTrusted {
      items += [item("Allow Accessibility Access…", #selector(requestAccess)), .separator()]
    }
    let quit = NSMenuItem(title: "Quit Nudge", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    items += [
      item("Enabled", #selector(toggleEnabled), checked: isEnabled),
      item("Launch at Login", #selector(toggleLaunchAtLogin), checked: launchesAtLogin),
      item("Hide Menu Bar Icon", #selector(hideIcon)),
      .separator(),
      item("About Nudge", #selector(showAbout)),
      quit,
    ]
    return items
  }

  // MARK: - Actions

  @objc private func requestAccess() {
    let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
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
