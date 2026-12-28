import AppKit

/// macOS's built-in "drag any window with ⌃⌘ + click" gesture. It has no switch in System Settings.
enum NativeDrag {
  static let defaultsKey = "NSWindowShouldDragOnGesture"
  static let enableCommand = "defaults write -g \(defaultsKey) -bool true"

  static var isOn: Bool { UserDefaults.standard.bool(forKey: defaultsKey) }

  /// Terminal runs a `.command` file when it opens one, so this needs no permission to control Terminal.
  static let script = """
    #!/bin/zsh
    echo '$ \(enableCommand)'
    if \(enableCommand); then
      echo 'The ⌃⌘ window drag is on. Restart apps that are already open to use it in them.'
    fi

    """

  static func writeScript(to directory: URL = FileManager.default.temporaryDirectory) throws -> URL {
    let url = directory.appendingPathComponent("Turn On Window Drag.command")
    try script.write(to: url, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
    return url
  }

  static func turnOnInTerminal() {
    do {
      let script = try writeScript()
      guard let terminal = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else {
        NSWorkspace.shared.open(script)
        return
      }
      NSWorkspace.shared.open([script], withApplicationAt: terminal, configuration: .init()) { _, error in
        if let error { DispatchQueue.main.async { show(error) } }
      }
    } catch {
      show(error)
    }
  }

  private static func show(_ error: Error) {
    NSApp.activate(ignoringOtherApps: true)
    NSAlert(error: error).runModal()
  }
}
