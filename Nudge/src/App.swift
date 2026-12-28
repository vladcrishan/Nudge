import AppKit

@main
enum NudgeApp {
  // `NSApplication.delegate` is weak, so the delegate is owned here.
  private static let delegate = AppDelegate()

  static func main() {
    NSApplication.shared.delegate = delegate
    NSApplication.shared.run()
  }
}
