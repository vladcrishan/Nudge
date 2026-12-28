import AppKit

/// What happens to one right-button press, kept free of side effects so it can be tested.
struct ResizePress {
  enum Action: Equatable {
    /// Leave the event to the app under the pointer.
    case pass
    /// Keep the event from the app.
    case swallow
    case begin
    case finish
    /// The press never became a drag: give the app its right click.
    case replayClick
  }

  /// Less movement than this is a click.
  static let dragThreshold: CGFloat = 4

  private(set) var start: CGPoint?
  private(set) var isResizing = false

  mutating func down(at point: CGPoint, canResize: Bool) -> Action {
    isResizing = false
    start = canResize ? point : nil
    return canResize ? .swallow : .pass
  }

  mutating func dragged(to point: CGPoint) -> Action {
    guard let start, !isResizing, hypot(point.x - start.x, point.y - start.y) > Self.dragThreshold else { return .pass }
    isResizing = true
    return .begin
  }

  mutating func up() -> Action {
    guard start != nil else { return .pass }
    defer { self = ResizePress() }
    return isResizing ? .finish : .replayClick
  }
}

/// Resizes the window under the pointer with ⌃⌘ + right-drag.
///
/// The event tap only exists while the prefix is held (or a press is being handled), so a slow or
/// dead tap can't affect input the rest of the time.
final class ResizeGesture {
  /// Marks right clicks Nudge posts itself, so the tap lets them through.
  private static let replayMarker: Int64 = 0x4E5544474552504C
  /// How long the button reads as up before a gesture without a mouse-up event is ended.
  private static let lostMouseUpDelay: CFTimeInterval = 0.5

  private let onResizing: (Bool) -> Void
  private var isPrefixHeld = false
  private var tap: CFMachPort?
  private var source: CFRunLoopSource?
  private var press = ResizePress()
  private var target: WindowManager.Entry?
  private var downEvent: CGEvent?
  private var resizer: WindowResizer?
  private var buttonUpSince: CFTimeInterval?

  /// `onResizing` is called on the main thread when a resize starts and ends.
  init(onResizing: @escaping (Bool) -> Void) {
    self.onResizing = onResizing
  }

  func prefixChanged(held: Bool) {
    isPrefixHeld = held
    updateTap()
  }

  func stop() {
    isPrefixHeld = false
    // A click still being held goes back to the app; its real mouse-up follows once the tap is gone.
    if press.start != nil, !press.isResizing, Self.isButtonDown, let downEvent { Self.replay(downEvent) }
    end()
  }

  /// Ends a resize whose mouse-up was never delivered (Secure Input, sleep, a disabled tap).
  func endIfButtonReleased() {
    guard press.start != nil, !Self.isButtonDown else { buttonUpSince = nil; return }
    let now = CACurrentMediaTime()
    let since = buttonUpSince ?? now
    buttonUpSince = since
    if now - since > Self.lostMouseUpDelay { end() }
  }

  /// Read from the hardware: the session doesn't count a press that the tap kept from it.
  private static var isButtonDown: Bool {
    CGEventSource.buttonState(.hidSystemState, button: .right)
  }

  private static func replay(_ event: CGEvent) {
    guard let copy = event.copy() else { return }
    copy.setIntegerValueField(.eventSourceUserData, value: replayMarker)
    copy.post(tap: .cghidEventTap)
  }

  // MARK: - Event tap

  private var needsTap: Bool { isPrefixHeld || press.start != nil }

  private func updateTap() {
    if needsTap, tap == nil {
      let mask = [CGEventType.rightMouseDown, .rightMouseDragged, .rightMouseUp].reduce(CGEventMask(0)) { $0 | 1 << $1.rawValue }
      // Fails without Accessibility access; then right-clicks simply aren't touched.
      guard let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
        callback: { _, type, event, info in
          guard let info else { return Unmanaged.passUnretained(event) }
          let gesture = Unmanaged<ResizeGesture>.fromOpaque(info).takeUnretainedValue()
          return gesture.handle(type, event) ? Unmanaged.passUnretained(event) : nil
        },
        userInfo: Unmanaged.passUnretained(self).toOpaque())
      else { return }
      source = CFMachPortCreateRunLoopSource(nil, tap, 0)
      CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
      self.tap = tap
    } else if !needsTap, tap != nil {
      // Not from inside the tap's own callback: the event it's deciding on could slip through.
      DispatchQueue.main.async { [weak self] in self?.removeTapIfUnneeded() }
    }
  }

  private func removeTapIfUnneeded() {
    guard !needsTap, let tap else { return }
    CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
    CFMachPortInvalidate(tap)
    self.tap = nil
    source = nil
  }

  /// Returns whether the app under the pointer gets the event.
  private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
      if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
      return true
    }
    if event.getIntegerValueField(.eventSourceUserData) == Self.replayMarker { return true }

    let action: ResizePress.Action
    switch type {
    case .rightMouseDown:
      let flags = NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue))
      target = CursorManager.isNativeDragPrefix(flags) ? WindowManager.movableWindow(at: event.location) : nil
      downEvent = event.copy()
      action = press.down(at: event.location, canResize: target != nil)
    case .rightMouseDragged:
      action = press.dragged(to: event.location)
      if action != .begin { resizer?.pointerMoved(to: event.location) }
    case .rightMouseUp:
      resizer?.pointerMoved(to: event.location)
      action = press.up()
    default:
      return true
    }

    switch action {
    case .pass:
      return true
    case .swallow:
      return false
    case .begin:
      begin(at: event.location)
      return true
    case .replayClick:
      if let downEvent { Self.replay(downEvent) }
      Self.replay(event)
      end()
      return false
    case .finish:
      end()
      return false
    }
  }

  private func begin(at location: CGPoint) {
    guard let target, let start = press.start else { return }
    let resizer = WindowResizer(pid: target.pid, bounds: target.bounds, start: start) { [weak self] failed in
      // The window can't be resized: drop the resize cursor, but keep handling the press until the button is up.
      guard let self, self.resizer === failed else { return }
      self.resizer = nil
      self.onResizing(false)
    }
    self.resizer = resizer
    NSRunningApplication(processIdentifier: target.pid)?.activate(options: .activateIgnoringOtherApps)
    resizer.pointerMoved(to: location)
    onResizing(true)
  }

  private func end() {
    let wasResizing = resizer != nil
    resizer?.finish()
    resizer = nil
    press = ResizePress()
    target = nil
    downEvent = nil
    buttonUpSince = nil
    updateTap()
    if wasResizing { onResizing(false) }
  }
}
