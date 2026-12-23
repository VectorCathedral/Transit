import SwiftUI

/// One train in a list of arrivals.
struct ArrivalRow: View {
    let arrival: Arrival
    let action: () -> Void

    private var trip: Trip { arrival.trip }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Capsule()
                    .fill(trip.line.color)
                    .frame(width: 6, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("To \(trip.destination)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    HStack(spacing: 4) {
                        Text("\(RailNetwork.line(trip.line).name), train \(trip.trainNumber)")
                        if !trip.isRunning {
                            Text("· Timetable")
                        } else if trip.minutesLate > 0 {
                            Text("·")
                            PunctualityLabel(trip: trip)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(Wording.eta(arrival.secondsAway))
                    .font(.subheadline.weight(trip.isRunning ? .bold : .medium))
                    .monospacedDigit()
                    .foregroundStyle(trip.isRunning ? Theme.ink : Theme.tertiary)
            }
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows every stop on this trip")
    }
}

/// A list of arrivals with lines between them.
struct ArrivalList: View {
    let arrivals: [Arrival]
    let emptyMessage: String
    let action: (Trip) -> Void

    var body: some View {
        if arrivals.isEmpty {
            Text(emptyMessage)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        } else {
            VStack(spacing: 0) {
                ForEach(arrivals) { arrival in
                    if arrival.id != arrivals.first?.id {
                        Divider().overlay(Theme.rule)
                    }
                    ArrivalRow(arrival: arrival) { action(arrival.trip) }
                }
            }
        }
    }
}
