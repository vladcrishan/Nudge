// Draws the README illustrations of Nudge's cursor feedback with generic placeholder windows.
// Usage: swift scripts/generate-readme-screenshots.swift
// Writes assets/screenshots/{hover,move,resize}.png (800×500 pt at 2x).
import AppKit

let size = NSSize(width: 800, height: 500)
let scale: CGFloat = 2
let outDir = URL(fileURLWithPath: "assets/screenshots", isDirectory: true)

// MARK: - Drawing helpers (AppKit coordinates: origin bottom-left)

func background() {
  let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.20, green: 0.27, blue: 0.45, alpha: 1),
    NSColor(calibratedRed: 0.08, green: 0.09, blue: 0.20, alpha: 1),
  ])!
  gradient.draw(in: NSRect(origin: .zero, size: size), angle: -60)
}

/// A generic app window: title bar with traffic lights, a sidebar and placeholder content.
func window(_ frame: NSRect, dimmed: Bool = false) {
  let radius: CGFloat = 12
  let body = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)

  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowColor = NSColor.black.withAlphaComponent(dimmed ? 0.25 : 0.45)
  shadow.shadowBlurRadius = dimmed ? 16 : 30
  shadow.shadowOffset = NSSize(width: 0, height: -10)
  shadow.set()
  NSColor(white: dimmed ? 0.90 : 0.98, alpha: 1).setFill()
  body.fill()
  NSGraphicsContext.restoreGraphicsState()

  NSGraphicsContext.saveGraphicsState()
  body.addClip()

  // Sidebar
  let titleHeight: CGFloat = 38
  let sidebar = NSRect(x: frame.minX, y: frame.minY, width: min(160, frame.width * 0.3), height: frame.height)
  NSColor(white: dimmed ? 0.85 : 0.93, alpha: 1).setFill()
  sidebar.fill()

  // Traffic lights
  let lights: [NSColor] = dimmed
    ? [NSColor(white: 0.78, alpha: 1), NSColor(white: 0.78, alpha: 1), NSColor(white: 0.78, alpha: 1)]
    : [NSColor(calibratedRed: 1.00, green: 0.37, blue: 0.34, alpha: 1),
       NSColor(calibratedRed: 1.00, green: 0.74, blue: 0.18, alpha: 1),
       NSColor(calibratedRed: 0.16, green: 0.79, blue: 0.25, alpha: 1)]
  for (i, color) in lights.enumerated() {
    color.setFill()
    NSBezierPath(ovalIn: NSRect(x: frame.minX + 16 + CGFloat(i) * 20, y: frame.maxY - titleHeight / 2 - 6, width: 12, height: 12)).fill()
  }

  // Placeholder rows in the sidebar and content
  let bar = NSColor(white: dimmed ? 0.75 : 0.82, alpha: 1)
  bar.setFill()
  var y = frame.maxY - titleHeight - 26
  while y > frame.minY + 20 {
    NSBezierPath(roundedRect: NSRect(x: sidebar.minX + 16, y: y, width: sidebar.width - 40, height: 9), xRadius: 4.5, yRadius: 4.5).fill()
    y -= 26
  }
  let contentX = sidebar.maxX + 24
  let contentWidth = frame.maxX - contentX - 24
  if contentWidth > 40 {
    NSColor(white: dimmed ? 0.70 : 0.30, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: contentX, y: frame.maxY - titleHeight - 34, width: contentWidth * 0.5, height: 14), xRadius: 7, yRadius: 7).fill()
    bar.setFill()
    y = frame.maxY - titleHeight - 66
    var i = 0
    while y > frame.minY + 24 {
      let w = contentWidth * [1.0, 0.92, 0.97, 0.6][i % 4]
      NSBezierPath(roundedRect: NSRect(x: contentX, y: y, width: w, height: 9), xRadius: 4.5, yRadius: 4.5).fill()
      y -= 22
      i += 1
      if i % 4 == 0 { y -= 14 }
    }
  }
  NSGraphicsContext.restoreGraphicsState()

  NSColor.black.withAlphaComponent(0.12).setStroke()
  body.lineWidth = 1
  body.stroke()
}

/// Where the window was before the gesture.
/// `onWindow`: drawn over a light window, so it uses a dark accent stroke and no fill.
func ghost(_ frame: NSRect, onWindow: Bool = false) {
  let path = NSBezierPath(roundedRect: frame, xRadius: 12, yRadius: 12)
  if !onWindow {
    NSColor.white.withAlphaComponent(0.08).setFill()
    path.fill()
  }
  (onWindow ? NSColor(calibratedRed: 0.20, green: 0.40, blue: 0.95, alpha: 0.9) : NSColor.white.withAlphaComponent(0.55)).setStroke()
  path.lineWidth = 2
  path.setLineDash([8, 6], count: 2, phase: 0)
  path.stroke()
}

/// Draws an NSCursor so its hot spot lands on `point`, at 1.5× the system size for legibility.
func cursor(_ cursor: NSCursor, at point: NSPoint) {
  let zoom: CGFloat = 1.5
  let image = cursor.image
  let hot = cursor.hotSpot  // measured from the image's top-left
  let rect = NSRect(x: point.x - hot.x * zoom, y: point.y - (image.size.height - hot.y) * zoom,
                    width: image.size.width * zoom, height: image.size.height * zoom)
  image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
}

/// Keycaps plus a caption in the bottom-left corner.
func caption(keys: [String], text: String) {
  let keyFont = NSFont.systemFont(ofSize: 17, weight: .semibold)
  let textFont = NSFont.systemFont(ofSize: 16, weight: .medium)
  var x: CGFloat = 28
  let y: CGFloat = 26
  for key in keys {
    let label = NSAttributedString(string: key, attributes: [.font: keyFont, .foregroundColor: NSColor.white])
    let w = max(34, label.size().width + 18)
    let cap = NSRect(x: x, y: y, width: w, height: 34)
    NSColor.white.withAlphaComponent(0.16).setFill()
    NSBezierPath(roundedRect: cap, xRadius: 8, yRadius: 8).fill()
    NSColor.white.withAlphaComponent(0.35).setStroke()
    NSBezierPath(roundedRect: cap.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8).stroke()
    label.draw(at: NSPoint(x: cap.midX - label.size().width / 2, y: cap.midY - label.size().height / 2))
    x += w + 8
  }
  let label = NSAttributedString(string: text, attributes: [.font: textFont, .foregroundColor: NSColor.white.withAlphaComponent(0.92)])
  label.draw(at: NSPoint(x: x + 6, y: y + 17 - label.size().height / 2))
}

func render(_ name: String, _ draw: () -> Void) throws {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                             colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = size
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  draw()
  NSGraphicsContext.restoreGraphicsState()
  let url = outDir.appendingPathComponent("\(name).png")
  try rep.representation(using: .png, properties: [:])!.write(to: url)
  print("wrote \(url.path)")
}

// MARK: - Scenes

try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let backWindow = NSRect(x: 470, y: 150, width: 290, height: 300)

try render("hover") {
  background()
  window(backWindow, dimmed: true)
  let front = NSRect(x: 90, y: 110, width: 440, height: 300)
  window(front)
  cursor(.openHand, at: NSPoint(x: 360, y: 250))
  caption(keys: ["⌃", "⌘"], text: "Hold over a window: open hand")
}

try render("move") {
  background()
  window(backWindow, dimmed: true)
  let start = NSRect(x: 90, y: 110, width: 440, height: 300)
  let moved = start.offsetBy(dx: 150, dy: 40)
  ghost(start)
  window(moved)
  cursor(.closedHand, at: NSPoint(x: 360 + 150, y: 250 + 40))
  caption(keys: ["Move shortcut"], text: "Drag to move: closed hand")
}

try render("resize") {
  background()
  window(backWindow, dimmed: true)
  let start = NSRect(x: 90, y: 170, width: 380, height: 260)
  let grown = NSRect(x: 90, y: 90, width: 560, height: 340)
  window(grown)
  ghost(start, onWindow: true)
  let resize: NSCursor
  if #available(macOS 15.0, *) {
    resize = .frameResize(position: .bottomRight, directions: .all)
  } else {
    resize = .crosshair
  }
  cursor(resize, at: NSPoint(x: grown.maxX - 26, y: grown.minY + 26))
  caption(keys: ["Resize shortcut"], text: "Drag to resize: resize cursor")
}
