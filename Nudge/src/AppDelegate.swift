import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
  private var statusMenu: StatusMenu?

  func applicationDidFinishLaunching(_ notification: Notification) {
    CursorManager.shared.start()
    statusMenu = StatusMenu()
    waitForAccessibilityAccess()
  }

  /// Opening Nudge again brings back a hidden menu bar icon.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    Preferences.showMenuBarIcon = true
    statusMenu?.update()
    return true
  }

  func applicationWillTerminate(_ notification: Notification) {
    CursorManager.shared.stop()
  }

  /// Keyboard monitors added without Accessibility access may stay silent after it is granted, so add them again.
  private func waitForAccessibilityAccess() {
    guard !AXIsProcessTrusted() else { return }
    Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
      guard AXIsProcessTrusted() else { return }
      timer.invalidate()
      CursorManager.shared.stop()
      CursorManager.shared.start()
    }
  }
}
