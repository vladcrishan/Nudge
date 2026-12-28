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

  static var outlinedMenuBarIcon: Bool {
    get { bool("outlinedMenuBarIcon") }
    set { UserDefaults.standard.set(newValue, forKey: "outlinedMenuBarIcon") }
  }

  /// Ignored until the user edits the list: screen overlays, and games, which don't want a hand drawn over them.
  static let defaultIgnoredApps = [
    "com.pointum.hazeover": "HazeOver",
    "com.pointum.hazeover-setapp": "HazeOver (Setapp)",
    "pl.maketheweb.cleanshotx": "CleanShot X",
    "pl.maketheweb.cleanshotx-setapp": "CleanShot X (Setapp)",
    "com.mojang.minecraft": "Minecraft",
    "com.riotgames.leagueoflegends": "League of Legends",
  ]

  /// Bundle identifiers of the apps that don't get the hand cursor.
  static var ignoredApps: Set<String> {
    get { UserDefaults.standard.stringArray(forKey: "ignoredApps").map(Set.init) ?? Set(defaultIgnoredApps.keys) }
    set { UserDefaults.standard.set(newValue.sorted(), forKey: "ignoredApps") }
  }

  /// These settings are on until turned off.
  private static func bool(_ key: String) -> Bool {
    UserDefaults.standard.object(forKey: key) as? Bool ?? true
  }
}
