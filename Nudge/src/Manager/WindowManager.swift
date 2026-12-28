import AppKit

/// Finds the window under the pointer from the window server's list. Needs no Accessibility access.
enum WindowManager {
  typealias Entry = (pid: pid_t, layer: Int, alpha: Double, bounds: CGRect)

  /// Overlays that cover the screen, and games, which don't want a hand drawn over them.
  private static let ignoredBundleIDs: Set<String> = [
    "com.apple.notificationcenterui",
    "pl.maketheweb.cleanshotx",
    "pl.maketheweb.cleanshotx-setapp",
    "com.pointum.hazeover",
    "com.pointum.hazeover-setapp",
    "com.mojang.minecraft",
    "com.riotgames.leagueoflegends",
  ]
  /// Executables that can run without a bundle identifier (Minecraft Java Edition runs as bare `java`).
  private static let ignoredExecutables: Set<String> = ["java", "javaw"]

  /// Whether `point` (Core Graphics coordinates, origin top-left) is over another app's window:
  /// not the desktop, menu bar or Dock, and not an ignored app.
  static func isMovableWindow(at point: CGPoint) -> Bool {
    guard let pid = topWindowOwner(onScreenWindows(), at: point, ownPID: getpid()) else { return false }
    let app = NSRunningApplication(processIdentifier: pid)
    return !isIgnored(bundleID: app?.bundleIdentifier, executable: app?.executableURL?.lastPathComponent)
  }

  static func isIgnored(bundleID: String?, executable: String?) -> Bool {
    ignoredBundleIDs.contains(bundleID ?? "") || ignoredExecutables.contains(executable?.lowercased() ?? "")
  }

  /// The app that owns the front-most window under `point`. `windows` are ordered front to back.
  /// Only app windows count: layers from normal up to (not including) the Dock. That skips the Dock's
  /// invisible full-screen window, the menu bar, cursor-level overlays and the desktop.
  static func topWindowOwner(_ windows: [Entry], at point: CGPoint, ownPID: pid_t) -> pid_t? {
    let appLayers = Int(CGWindowLevelForKey(.normalWindow))..<Int(CGWindowLevelForKey(.dockWindow))
    return windows.first {
      $0.pid != ownPID && $0.alpha > 0 && appLayers.contains($0.layer) && $0.bounds.contains(point)
    }?.pid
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
