import SwiftUI

/// A train on the map: a coloured dot with an arrow pointing the way it is going.
struct TrainMarker: View {
    let trip: Trip
    let angle: Double
    /// Seconds to show beside the marker, or nil for no label.
    let countdown: TimeInterval?
    let isFocused: Bool
    /// Puts the label on the right when the train is near the left edge of the screen.
    let showsCountdownAfter: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    private var size: CGFloat { isFocused ? 28 : 20 }
    private var isQuiet: Bool { trip.signal != .live }

    var body: some View {
        ZStack {
            if isFocused { pulse }
            Circle()
                .fill(.black.opacity(0.14))
                .frame(width: size + 6, height: size + 6)
            // A hollow marker means the box on the train has gone quiet.
            Circle()
                .fill(isQuiet ? Theme.card : trip.line.color)
                .overlay { Circle().strokeBorder(isQuiet ? trip.line.color : .white, lineWidth: 2.5) }
                .frame(width: size, height: size)
            Image(systemName: "chevron.right")
                .font(.system(size: isFocused ? 12 : 9, weight: .heavy))
                .foregroundStyle(isQuiet ? trip.line.color : trip.line.arrowColor)
                .rotationEffect(.degrees(angle))
                .animation(nil, value: angle)
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        .overlay(alignment: showsCountdownAfter ? .trailing : .leading) {
            if let countdown { label(countdown) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
        .accessibilityAddTraits(isFocused ? [.isButton, .isSelected] : .isButton)
    }

    private var description: String {
        let next = trip.nextCall?.station ?? trip.destination
        return "Train \(trip.trainNumber) to \(trip.destination), next stop \(next)"
    }

    @ViewBuilder
    private var pulse: some View {
        if reduceMotion {
            Circle().fill(trip.line.color.opacity(0.22))
        } else {
            Circle()
                .fill(trip.line.color)
                .scaleEffect(isPulsing ? 1.25 : 0.55)
                .opacity(isPulsing ? 0 : 0.5)
                .animation(.easeOut(duration: 2).repeatForever(autoreverses: false), value: isPulsing)
                .onAppear { isPulsing = true }
        }
    }

    private func label(_ seconds: TimeInterval) -> some View {
        Text(Wording.eta(seconds))
            .font(.caption.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(Theme.onInk)
            .padding(.horizontal, 11)
            .frame(height: 24)
            .background(Theme.ink, in: Capsule())
            .fixedSize()
            // Sit just outside the marker, on whichever side has room.
            .alignmentGuide(.leading) { $0[.trailing] - 2 }
            .alignmentGuide(.trailing) { $0[.leading] + 2 }
    }
}
