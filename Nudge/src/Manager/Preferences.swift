import Foundation

enum Preferences {
  static var isEnabled: Bool {
    get { bool("nudgeEnabled") }
    set { UserDefaults.standard.set(newValue, forKey: "nudgeEnabled") }
  }

  static var showMenuBarIcon: Bool {
    get { bool("showMenuBarIcon") }
    set { UserDefaults.standard.set(newValue, forKey: "showMenuBarIcon") }
  }

  /// Both settings are on until turned off.
  private static func bool(_ key: String) -> Bool {
    UserDefaults.standard.object(forKey: key) as? Bool ?? true
  }
}
