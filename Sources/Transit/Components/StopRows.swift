import SwiftUI

/// The coloured rail that runs down the left of a stop list.
private struct RailColumn<Node: View>: View {
    let above: Color?
    let below: Color?
    @ViewBuilder let node: Node

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                Rectangle().fill(above ?? .clear)
                Rectangle().fill(below ?? .clear)
            }
            .frame(width: 6)
            node
        }
        .frame(width: 52)
        .accessibilityHidden(true)
    }
}

/// One station in a stop list.
struct StopRow: View {
    let station: String
    /// The text on the right, such as "6 min" or "Departed".
    let detail: String
    let color: Color
    var isFirst = false
    var isLast = false
    var isHome = false
    var hasDeparted = false
    let action: () -> Void

    private var railColor: Color { hasDeparted ? color.opacity(0.38) : color }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                RailColumn(above: isFirst ? nil : railColor, below: isLast ? nil : railColor) {
                    if isHome {
                        ring(size: 22, width: 4, stroke: Theme.ink)
                    } else {
                        ring(size: 16, width: 3, stroke: railColor)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(station).fontWeight(isHome ? .bold : .medium)
                    if isHome {
                        Text("Your stop").font(.caption).foregroundStyle(Theme.secondary)
                    }
                }
                Spacer(minLength: 8)
                Text(detail)
                    .font(.subheadline.weight(isHome ? .bold : .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(hasDeparted ? Theme.tertiary : Theme.ink)
            .padding(.trailing, 16)
            .frame(minHeight: isHome ? 58 : 48)
            .background(isHome ? color.opacity(0.11) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func ring(size: CGFloat, width: CGFloat, stroke: Color) -> some View {
        ZStack {
            // A solid base first, so the rail doesn't show through a faded ring.
            Circle().fill(Theme.card)
            Circle().strokeBorder(stroke, lineWidth: width)
        }
        .frame(width: size, height: size)
    }
}

/// The train itself, sitting between two stops.
struct TrainRow: View {
    let label: String
    let color: Color
    /// The colour of the track it has already covered.
    var behind: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                RailColumn(above: behind ?? color, below: color) {
                    Image(systemName: "tram.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.onInk)
                        .frame(width: 26, height: 26)
                        .background(Theme.ink, in: Circle())
                }
                Text(label)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
