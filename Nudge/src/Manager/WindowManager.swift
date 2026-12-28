import AppKit

/// Finds the window under the pointer from the window server's list. Needs no Accessibility access.
enum WindowManager {
  typealias Entry = (pid: pid_t, layer: Int, alpha: Double, bounds: CGRect)

  /// Executables that can run without a bundle identifier (Minecraft Java Edition runs as bare `java`).
  private static let ignoredExecutables: Set<String> = ["java", "javaw"]

  /// Whether `point` (Core Graphics coordinates, origin top-left) is over another app's window:
  /// not the desktop, menu bar or Dock, and not an ignored app.
  static func isMovableWindow(at point: CGPoint) -> Bool {
    movableWindow(at: point) != nil
  }

  static func movableWindow(at point: CGPoint) -> Entry? {
    guard let window = topWindow(onScreenWindows(), at: point, ownPID: getpid()) else { return nil }
    let app = NSRunningApplication(processIdentifier: window.pid)
    return isIgnored(bundleID: app?.bundleIdentifier, executable: app?.executableURL?.lastPathComponent) ? nil : window
  }

  static func isIgnored(bundleID: String?, executable: String?) -> Bool {
    bundleID == "com.apple.notificationcenterui"
      || Preferences.ignoredApps.contains(bundleID ?? "")
      || ignoredExecutables.contains(executable?.lowercased() ?? "")
  }

  /// The front-most app window under `point`. `windows` are ordered front to back.
  /// Only app windows count: layers from normal up to (not including) the Dock. That skips the Dock's
  /// invisible full-screen window, the menu bar, cursor-level overlays and the desktop.
  static func topWindow(_ windows: [Entry], at point: CGPoint, ownPID: pid_t) -> Entry? {
    let appLayers = Int(CGWindowLevelForKey(.normalWindow))..<Int(CGWindowLevelForKey(.dockWindow))
    return windows.first {
      $0.pid != ownPID && $0.alpha > 0 && appLayers.contains($0.layer) && $0.bounds.contains(point)
    }
  }

  private static func onScreenWindows() -> [Entry] {
    let list = CGWindowListCopyWindowInfo([.excludeDesktopElements, .optionOnScreenOnly], kCGNullWindowID) as? [[String: AnyObject]] ?? []
    return list.compactMap { info in
      guard let pid = info[kCGWindowOwnerPID as String] as? pid_t,
            let frame = info[kCGWindowBounds as String] as? [String: CGFloat],
            let bounds = CGRect(dictionaryRepresentation: frame as CFDictionary) else { return nil }
      return (pid, info[kCGWindowLayer as String] as? Int ?? 0, info[kCGWindowAlpha as String] as? Double ?? 1, bounds)
    }
  }
}
