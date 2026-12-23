import SwiftUI

/// The small coloured bar in front of a line's name.
struct LinePill: View {
    let line: LineID

    var body: some View {
        Capsule()
            .fill(line.color)
            .frame(width: 18, height: 6)
            .accessibilityHidden(true)
    }
}

/// The large countdown, such as "6 min".
struct Countdown: View {
    let seconds: TimeInterval
    var size: CGFloat = 42

    private var minutes: Int { Wording.minutes(seconds) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if minutes == 0 {
                number("Now")
            } else if minutes < 60 {
                number("\(minutes)")
                unit("min")
            } else {
                number("\(minutes / 60)")
                unit("h")
                number("\(minutes % 60)")
                unit("min")
            }
        }
        .lineLimit(1)
        .fixedSize()
        .animation(.snappy, value: minutes)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Wording.eta(seconds))
    }

    private func number(_ text: String) -> some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .monospacedDigit()
            .contentTransition(.numericText())
    }

    private func unit(_ text: String) -> some View {
        Text(text).font(.callout.weight(.semibold))
    }
}

/// "On time" or "3 min late".
struct PunctualityLabel: View {
    let trip: Trip

    var body: some View {
        Text(Wording.punctuality(trip))
            .foregroundStyle(trip.minutesLate == 0 ? Theme.onTime : Theme.late)
    }
}

/// A round-cornered button that can be switched on, used for lines and branches.
struct ChipButton: View {
    let title: String
    var dot: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let dot {
                    Circle().fill(dot).frame(width: 9, height: 9)
                }
                Text(title).font(.footnote.weight(.semibold))
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .foregroundStyle(isSelected ? Theme.onInk : Theme.ink)
            .background(isSelected ? Theme.ink : Theme.card, in: Capsule())
            .overlay { Capsule().strokeBorder(isSelected ? Theme.ink : Theme.rule, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The full-width button at the bottom of a screen or sheet.
struct WideButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(Theme.onInk)
                .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Shown when the server can't be reached. The last known trains stay on screen.
struct OfflineBanner: View {
    var body: some View {
        Label("Can't reach the server. Times may be out of date.", systemImage: "wifi.slash")
            .font(.footnote.weight(.medium))
            .foregroundStyle(Theme.late)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
