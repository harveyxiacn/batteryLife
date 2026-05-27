import AppKit

final class BatteryLevelView: NSView {
    var percentage: Double = 0 {
        didSet {
            needsDisplay = true
        }
    }

    var fillColor: NSColor = .controlAccentColor {
        didSet {
            needsDisplay = true
        }
    }

    override var isFlipped: Bool {
        true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let bounds = bounds.insetBy(dx: 0.5, dy: 0.5)
        let radius: CGFloat = min(5, bounds.height / 2)
        let backgroundPath = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)

        NSColor.separatorColor.withAlphaComponent(0.45).setFill()
        backgroundPath.fill()

        let clamped = max(0, min(100, percentage))
        guard clamped > 0 else {
            return
        }

        let fillWidth = max(bounds.height, bounds.width * CGFloat(clamped / 100))
        let fillRect = NSRect(x: bounds.minX, y: bounds.minY, width: min(fillWidth, bounds.width), height: bounds.height)
        let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: radius, yRadius: radius)
        fillColor.setFill()
        fillPath.fill()
    }
}
