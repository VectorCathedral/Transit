import SwiftUI

/// The short line of stops in the bottom card, with the train moving along it.
struct StopStrip: View {
    let trip: Trip
    let homeStation: String

    var body: some View {
        let range = trip.stripStops(towards: homeStation)
        let stops = Array(trip.calls[range])

        VStack(spacing: 4) {
            GeometryReader { geo in
                let gap = geo.size.width / CGFloat(max(stops.count, 1))
                let middle = geo.size.height / 2

                Capsule()
                    .fill(trip.line.color)
                    .frame(width: gap * CGFloat(max(stops.count - 1, 0)), height: 5)
                    .position(x: geo.size.width / 2, y: middle)

                ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                    marker(isHome: stop.station == homeStation)
                        .position(x: gap * (CGFloat(index) + 0.5), y: middle)
                }

                if let position = trainPosition(in: range) {
                    train
                        .position(x: gap * (CGFloat(position) + 0.5), y: middle)
                        .animation(.linear(duration: 1), value: position)
                }
            }
            .frame(height: 22)

            HStack(alignment: .top, spacing: 0) {
                ForEach(stops) { stop in
                    let isHome = stop.station == homeStation
                    Text(stop.station)
                        .font(.caption2.weight(isHome ? .bold : .medium))
                        .foregroundStyle(isHome ? Theme.ink : Theme.tertiary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// How many stops along the strip the train is, if it's on the strip at all.
    private func trainPosition(in range: Range<Int>) -> Double? {
        guard let travelled = trip.stopsTravelled else { return nil }
        let position = travelled - Double(range.lowerBound)
        return position >= 0 && position <= Double(range.count - 1) ? position : nil
    }

    private func marker(isHome: Bool) -> some View {
        ZStack {
            Circle().fill(Theme.card)
            Circle().strokeBorder(isHome ? Theme.ink : trip.line.color, lineWidth: isHome ? 3.5 : 2.5)
        }
        .frame(width: isHome ? 17 : 11, height: isHome ? 17 : 11)
    }

    private var train: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 9, weight: .heavy))
            .foregroundStyle(trip.line.arrowColor)
            .frame(width: 20, height: 20)
            .background(trip.line.color, in: Circle())
            .overlay { Circle().stroke(Theme.card, lineWidth: 2.5) }
    }
}
