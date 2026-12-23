import SwiftUI

/// Where the trip starts and ends.
struct TripEndsCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                row(label: "From", station: model.tripStart, choice: .tripStart) {
                    Circle()
                        .strokeBorder(Theme.ink, lineWidth: 3.5)
                }
                Divider().overlay(Theme.rule)
                row(label: "Where to?", station: model.tripEnd, choice: .tripEnd) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Theme.ink)
                }
            }
            if model.tripEnd != nil {
                VStack(spacing: 0) {
                    iconButton("arrow.up.arrow.down", label: "Reverse the trip") {
                        model.reverseTrip()
                    }
                    iconButton("xmark", label: "Clear the trip") {
                        model.clearTrip()
                    }
                }
                .padding(.trailing, 6)
            }
        }
        .cardStyle()
    }

    private func row<Marker: View>(label: String, station: String?, choice: StationChoice,
                                   @ViewBuilder marker: () -> Marker) -> some View {
        Button {
            model.choosing = choice
        } label: {
            HStack(spacing: 14) {
                marker()
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(label)
                        .font(.footnote)
                        .foregroundStyle(Theme.tertiary)
                    Text(station ?? "Choose a station")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(station == nil ? Theme.tertiary : Theme.ink)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func iconButton(_ name: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 62)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// The ways to get there that the rider can choose from.
struct JourneyList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let journeys = model.journeyOptions

        if journeys.isEmpty {
            Text(emptyMessage)
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
        } else {
            Text("Ways to get there")
                .font(.headline)
                .foregroundStyle(Theme.ink)
            VStack(spacing: 0) {
                ForEach(journeys) { journey in
                    if journey.id != journeys.first?.id {
                        Divider().overlay(Theme.rule)
                    }
                    JourneyRow(journey: journey) { model.start(journey) }
                }
            }
            .padding(.horizontal, 16)
            .cardStyle()
        }
    }

    private var emptyMessage: String {
        let start = model.tripStart
        let end = model.tripEnd ?? ""
        if start == end { return "You're already there. Choose a different station." }
        return "No trains can get you from \(start) to \(end) at the moment, even with a change."
    }
}

/// One way to get there.
private struct JourneyRow: View {
    let journey: Journey
    let action: () -> Void

    private var leaves: String {
        let minutes = Wording.minutes(journey.board.secondsAway)
        return minutes == 0 ? "Leaves now" : "Leaves in \(Wording.eta(journey.board.secondsAway))"
    }

    private var summary: String {
        let route = journey.changeStation.map { "Change at \($0)" }
            ?? "Direct on train \(journey.rides[0].trip.trainNumber)"
        return "\(route), \(Wording.eta(journey.duration)) trip"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                HStack(spacing: 3) {
                    ForEach(journey.rides) { ride in
                        Capsule()
                            .fill(ride.trip.line.color)
                            .frame(width: 6, height: 34)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(leaves)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    Text(summary)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Wording.eta(journey.exit.secondsAway))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                    Text("arrives")
                        .font(.caption)
                        .foregroundStyle(Theme.tertiary)
                }
            }
            .frame(minHeight: 66)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows where to get on and off")
    }
}

/// The chosen journey, one train after the other.
struct JourneyDetail: View {
    let journey: Journey

    @Environment(AppModel.self) private var model

    private var title: String {
        if journey.hasArrived { return "You have arrived" }
        let minutes = Wording.minutes(journey.exit.secondsAway)
        let time = minutes == 0 ? "now" : "in \(Wording.eta(journey.exit.secondsAway))"
        return "Get off at \(journey.exit.station) \(time)"
    }

    var body: some View {
        Button {
            model.leaveJourney()
        } label: {
            Label("All options", systemImage: "chevron.left")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title.bold())
                .foregroundStyle(Theme.ink)
            Text(journey.changeStation.map { "One change, at \($0)" } ?? "Direct, no changes")
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
        }

        ForEach(journey.rides) { ride in
            RideCard(ride: ride, isLast: ride.id == journey.rides.last?.id)
        }
    }
}

/// One train of the journey, from getting on to getting off.
private struct RideCard: View {
    let ride: Ride
    /// False when the rider changes to another train afterwards.
    let isLast: Bool

    @Environment(AppModel.self) private var model

    private var trip: Trip { ride.trip }
    private var color: Color { trip.line.color }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                LinePill(line: trip.line)
                Text("Train \(trip.trainNumber) to \(trip.destination)")
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                if trip.isRunning {
                    PunctualityLabel(trip: trip).fontWeight(.semibold)
                } else {
                    Text("Timetable").foregroundStyle(Theme.tertiary)
                }
            }
            .font(.subheadline)
            stops
        }
    }

    private var stops: some View {
        let next = trip.calls.firstIndex { !$0.hasDeparted } ?? 0
        let isMoving = trip.stopsTravelled != nil && !ride.hasArrived

        return VStack(spacing: 0) {
            ForEach(Array(zip(ride.calls.indices, ride.calls)), id: \.1.id) { index, call in
                if isMoving && index == next && index > ride.boardIndex {
                    TrainRow(label: "Train \(trip.trainNumber) is here", color: color,
                             behind: color.opacity(0.38)) {
                        model.tab = .map
                    }
                }
                StopRow(
                    station: call.station,
                    detail: detail(for: call, at: index),
                    color: color,
                    isFirst: index == ride.boardIndex,
                    isLast: index == ride.exitIndex,
                    note: note(at: index),
                    hasDeparted: call.hasDeparted || ride.hasArrived
                ) {
                    model.openStation = StationSelection(name: call.station)
                }
            }
        }
        .padding(.vertical, 6)
        .cardStyle()
    }

    private func note(at index: Int) -> String? {
        if index == ride.boardIndex { return "Get on here" }
        if index == ride.exitIndex { return isLast ? "Get off here" : "Change trains here" }
        return nil
    }

    private func detail(for call: Call, at index: Int) -> String {
        if ride.hasArrived { return index == ride.exitIndex ? "Arrived" : "Departed" }
        return call.hasDeparted ? "Departed" : Wording.eta(call.secondsAway)
    }
}
