import PrinceClockInCore
import SwiftUI

/// The ring round a tile's state mark: the share of the session left, clockwise from 12. It is
/// hidden from VoiceOver, since the tile's label says the state and time.
struct TimerRing: View {
    static let diameter: CGFloat = 22
    private static let lineWidth: CGFloat = 2.5
    private static let dashCount: CGFloat = 12
    /// Half a dash period, so the dashes meet evenly round the circle.
    private static let dashLength = .pi * (diameter - lineWidth) / (2 * dashCount)

    let ring: TileRing
    let mark: String
    let colour: Color
    /// Draws the arc empty; turning it off sweeps the arc to its fraction.
    let isAwaitingSweep: Bool

    var body: some View {
        ZStack {
            switch ring {
            case .arc(let fraction):
                track.stroke(colour.opacity(0.25), lineWidth: Self.lineWidth)
                // Butt caps: a round cap would leave a dot on an empty arc.
                track.trim(from: 0, to: isAwaitingSweep ? 0 : fraction)
                    .stroke(colour, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                    .animation(isAwaitingSweep ? nil : .easeOut(duration: 0.8), value: isAwaitingSweep)
            case .empty:
                track.stroke(colour.opacity(0.25), lineWidth: Self.lineWidth)
            case .dashed:
                track.stroke(
                    colour.opacity(0.5),
                    style: StrokeStyle(lineWidth: Self.lineWidth, dash: [Self.dashLength]))
            }
            Image(systemName: mark)
                .font(.caption)
                .foregroundStyle(colour)
        }
        .frame(width: Self.diameter, height: Self.diameter)
        .accessibilityHidden(true)
    }

    /// Inset by half the line, so the stroke stays within the diameter.
    private var track: some Shape {
        Circle().inset(by: Self.lineWidth / 2)
    }
}

#Preview {
    HStack {
        TimerRing(ring: .arc(fraction: 0.65), mark: "checkmark", colour: Color("LoggedIn"), isAwaitingSweep: false)
        TimerRing(ring: .arc(fraction: 0.04), mark: "clock", colour: Color("Expiring"), isAwaitingSweep: false)
        TimerRing(ring: .empty, mark: "xmark", colour: Color("Expired"), isAwaitingSweep: false)
        TimerRing(ring: .empty, mark: "clock.badge.checkmark", colour: Color("LoggedIn"), isAwaitingSweep: false)
        TimerRing(ring: .dashed, mark: "timer", colour: .secondary, isAwaitingSweep: false)
    }
    .padding()
}
