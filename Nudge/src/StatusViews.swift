import AppKit

/// What Nudge needs in order to work, as shown at the top of the menu.
struct SetupStatus: Equatable {
  var isTrusted: Bool
  var isDragOn: Bool
  var isEnabled: Bool

  static var current: SetupStatus {
    SetupStatus(isTrusted: AXIsProcessTrusted(), isDragOn: NativeDrag.isOn, isEnabled: Preferences.isEnabled)
  }

  var summary: (text: String, color: NSColor) {
    if !isTrusted || !isDragOn { return ("Setup needed", .systemOrange) }
    return isEnabled ? ("Ready", .systemGreen) : ("Off", .systemGray)
  }

  var access: (text: String, color: NSColor) {
    isTrusted ? ("Allowed", .systemGreen) : ("Not allowed", .systemOrange)
  }

  var drag: (text: String, color: NSColor) {
    isDragOn ? ("On", .systemGreen) : ("Off", .systemOrange)
  }
}

/// The informational rows of the menu. Plain views, so the menu doesn't highlight them.
enum StatusViews {
  /// App icon, name and overall status.
  static func header(_ status: SetupStatus) -> NSView {
    let icon = NSImageView(image: NSApp.applicationIconImage)
    icon.setAccessibilityElement(false)
    icon.widthAnchor.constraint(equalToConstant: 36).isActive = true
    icon.heightAnchor.constraint(equalToConstant: 36).isActive = true
    let name = label("Nudge", font: .systemFont(ofSize: 13, weight: .semibold), color: .labelColor)
    let text = NSStackView(views: [name, state(status.summary, textColor: .secondaryLabelColor)])
    text.orientation = .vertical
    text.alignment = .leading
    text.spacing = 1
    let row = NSStackView(views: [icon, text])
    row.spacing = 8
    return padded(row, vertical: 4)
  }

  /// One line for each thing Nudge needs.
  static func details(_ status: SetupStatus) -> NSView {
    rows([("Accessibility", status.access), ("⌃⌘ Window Drag", status.drag)].map { ($0, state($1, textColor: .labelColor)) })
  }

  /// The mouse gestures and what they do.
  static func shortcuts() -> NSView {
    rows([("Move Window", "⌃⌘ + Left-Click Drag"), ("Resize Window", "⌃⌘ + Right-Click Drag")].map {
      ($0, label($1, font: .systemFont(ofSize: 12), color: .labelColor))
    })
  }

  /// Titles on the left, values on the right. The fixed title width lines the values up across sections.
  private static func rows(_ rows: [(title: String, value: NSView)]) -> NSView {
    let grid = NSGridView(views: rows.map {
      [label($0.title, font: .systemFont(ofSize: 12), color: .secondaryLabelColor), $0.value]
    })
    grid.rowSpacing = 4
    grid.columnSpacing = 16
    grid.column(at: 0).width = 104
    return padded(grid, vertical: 3)
  }

  private static func state(_ state: (text: String, color: NSColor), textColor: NSColor) -> NSView {
    let dot = NSImageView(image: NSImage(size: NSSize(width: 7, height: 7), flipped: false) { rect in
      state.color.setFill()
      NSBezierPath(ovalIn: rect).fill()
      return true
    })
    dot.setAccessibilityElement(false)
    let row = NSStackView(views: [dot, label(state.text, font: .systemFont(ofSize: 12), color: textColor)])
    row.spacing = 5
    return row
  }

  private static func label(_ text: String, font: NSFont, color: NSColor) -> NSTextField {
    let label = NSTextField(labelWithString: text)
    label.font = font
    label.textColor = color
    return label
  }

  /// Lines the content up with the menu's checkmarks.
  private static func padded(_ content: NSView, vertical: CGFloat) -> NSView {
    let view = NSView()
    content.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(content)
    NSLayoutConstraint.activate([
      content.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
      content.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -14),
      content.topAnchor.constraint(equalTo: view.topAnchor, constant: vertical),
      content.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -vertical),
    ])
    view.frame.size = view.fittingSize
    view.autoresizingMask = .width
    return view
  }
}
