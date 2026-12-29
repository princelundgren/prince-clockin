import AppKit
import PrinceClockInCore

extension MenuBarGlyph {
    /// The 18×18 pt template image: a tilted key whose round end is a timer dial with a slice of
    /// time left, and for the failed and expiring states a badge cut into its bottom-right corner.
    /// Coordinates are in points with the origin at the bottom left.
    var image: NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // The layer keeps the badge's cut-outs from erasing what's behind the image.
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            drawTimerKey(in: context)
            drawBadge(in: context)
            context.endTransparencyLayer()
            return true
        }
        image.isTemplate = true
        return image
    }

    private func drawTimerKey(in context: CGContext) {
        context.setLineCap(.round)
        context.setLineJoin(.round)
        let dial = CGPoint(x: 6.6, y: 6.6)
        context.setLineWidth(1.3)
        context.strokeEllipse(in: CGRect(center: dial, radius: 5))
        context.move(to: dial)
        context.addArc(center: dial, radius: 3.4, startAngle: .pi / 2, endAngle: 0, clockwise: false)
        context.closePath()
        context.fillPath()
        // The shaft, then its two teeth.
        context.strokeLine(from: CGPoint(x: 9.5, y: 9.5), to: CGPoint(x: 15.8, y: 15.8), width: 2.2)
        context.strokeLine(from: CGPoint(x: 15.4, y: 15.4), to: CGPoint(x: 17, y: 13.8), width: 1.9)
        context.strokeLine(from: CGPoint(x: 12.8, y: 12.8), to: CGPoint(x: 14.6, y: 11), width: 1.9)
    }

    private func drawBadge(in context: CGContext) {
        guard self != .plain else { return }
        let badge = CGPoint(x: 13.2, y: 4.8)
        context.setBlendMode(.clear)
        context.fillEllipse(in: CGRect(center: badge, radius: 5.4))
        context.setBlendMode(.normal)
        context.fillEllipse(in: CGRect(center: badge, radius: 4.4))
        context.setBlendMode(.clear)
        switch self {
        case .plain:
            break
        case .failed:
            for rise in [1.8, -1.8] {
                context.strokeLine(
                    from: CGPoint(x: badge.x - 1.8, y: badge.y - rise),
                    to: CGPoint(x: badge.x + 1.8, y: badge.y + rise), width: 1.3)
            }
        case .expiring:
            context.strokeLine(
                from: CGPoint(x: badge.x, y: badge.y + 2.4), to: CGPoint(x: badge.x, y: badge.y - 0.2), width: 1.3)
            context.fillEllipse(in: CGRect(center: CGPoint(x: badge.x, y: badge.y - 2.1), radius: 0.8))
        }
        context.setBlendMode(.normal)
    }
}

private extension CGContext {
    func strokeLine(from start: CGPoint, to end: CGPoint, width: CGFloat) {
        setLineWidth(width)
        move(to: start)
        addLine(to: end)
        strokePath()
    }
}

private extension CGRect {
    init(center: CGPoint, radius: CGFloat) {
        self.init(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
    }
}
