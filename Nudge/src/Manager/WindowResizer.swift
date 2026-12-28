import AppKit
import ApplicationServices

/// Resizes one window from its bottom-right corner through the Accessibility API.
///
/// Each call waits for the target app to answer, so they all run on a background queue. Only the
/// newest pointer position is kept: a slow app skips steps instead of falling behind.
final class WindowResizer {
  static let sharedQueue = DispatchQueue(label: "app.nudge.resize", qos: .userInteractive)
  private static let enhancedUI = "AXEnhancedUserInterface" as CFString
  /// Limits how long an app that doesn't respond can hold up the queue (the default is 6 seconds).
  private static let setTimeout: Void = {
    AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 1)
  }()

  private let start: CGPoint
  private let queue: DispatchQueue
  private let lock = NSLock()
  private var latest: CGPoint?

  // Only used on `queue`.
  private var window: AXUIElement?
  private var initialSize = CGSize.zero
  private var lastSize = CGSize.zero
  private var appToRestore: AXUIElement?

  /// `onFailure` is called on the main thread if the window can't be found or resized.
  init(pid: pid_t, bounds: CGRect, start: CGPoint, queue: DispatchQueue = sharedQueue, onFailure: @escaping (WindowResizer) -> Void) {
    self.start = start
    self.queue = queue
    queue.async {
      Self.setTimeout
      if !self.attach(pid: pid, bounds: bounds) { DispatchQueue.main.async { onFailure(self) } }
    }
  }

  func pointerMoved(to point: CGPoint) {
    lock.lock()
    let isScheduled = latest != nil
    latest = point
    lock.unlock()
    if !isScheduled { queue.async { self.apply() } }
  }

  /// Runs after any resize still waiting.
  func finish() {
    queue.async {
      if let app = self.appToRestore { AXUIElementSetAttributeValue(app, Self.enhancedUI, kCFBooleanTrue) }
      self.appToRestore = nil
      self.window = nil
    }
  }

  /// Blocks until finished gestures have been applied and cleaned up.
  static func waitUntilIdle() {
    sharedQueue.sync {}
  }

  static func size(from initial: CGSize, start: CGPoint, to point: CGPoint) -> CGSize {
    CGSize(width: max(initial.width + point.x - start.x, 1), height: max(initial.height + point.y - start.y, 1))
  }

  /// The frame that matches `bounds`, else the first that contains `point`: overlapping windows of one app both contain it.
  static func index(of bounds: CGRect, in frames: [CGRect?], at point: CGPoint) -> Int? {
    frames.firstIndex {
      guard let f = $0 else { return false }
      return abs(f.minX - bounds.minX) < 1 && abs(f.minY - bounds.minY) < 1 && abs(f.width - bounds.width) < 1 && abs(f.height - bounds.height) < 1
    } ?? frames.firstIndex { $0?.contains(point) ?? false }
  }

  private func attach(pid: pid_t, bounds: CGRect) -> Bool {
    let app = AXUIElementCreateApplication(pid)
    guard let windows = Self.value(app, kAXWindowsAttribute) as? [AXUIElement] else { return false }
    let frames = windows.map(Self.frame)
    guard let index = Self.index(of: bounds, in: frames, at: start), let frame = frames[index] else { return false }
    let window = windows[index]
    var canResize = DarwinBoolean(false)
    guard Self.value(window, "AXFullScreen") as? Bool != true,
          AXUIElementIsAttributeSettable(window, kAXSizeAttribute as CFString, &canResize) == .success, canResize.boolValue
    else { return false }

    AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
    AXUIElementPerformAction(window, kAXRaiseAction as CFString)
    // Chromium and Electron apps turn this on for accessibility clients, and then resize slowly. Off for the gesture.
    if Self.value(app, Self.enhancedUI as String) as? Bool == true {
      AXUIElementSetAttributeValue(app, Self.enhancedUI, kCFBooleanFalse)
      appToRestore = app
    }
    self.window = window
    initialSize = frame.size
    lastSize = frame.size
    return true
  }

  private func apply() {
    lock.lock()
    let point = latest
    latest = nil
    lock.unlock()
    guard let window, let point else { return }
    var size = Self.size(from: initialSize, start: start, to: point)
    guard size != lastSize, let value = AXValueCreate(.cgSize, &size) else { return }
    if AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value) == .success { lastSize = size }
  }

  private static func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success ? value : nil
  }

  private static func frame(_ window: AXUIElement) -> CGRect? {
    var frame = CGRect.zero
    guard let position = value(window, kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
          let size = value(window, kAXSizeAttribute), CFGetTypeID(size) == AXValueGetTypeID(),
          AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin),
          AXValueGetValue(size as! AXValue, .cgSize, &frame.size) else { return nil }
    return frame
  }
}
