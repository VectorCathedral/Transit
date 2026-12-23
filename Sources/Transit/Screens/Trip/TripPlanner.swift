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

/// The trains that go all the way without a change.
struct DirectTrains: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let journeys = Array(model.directJourneys.prefix(4))

        if journeys.isEmpty {
            Text(emptyMessage)
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
        } else {
            Text("Direct trains")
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
        if RailNetwork.hasDirectRoute(between: start, and: end) {
            return "No train is running from \(start) to \(end) at the moment."
        }
        return "There's no direct train from \(start) to \(end). You'd need to change trains, which the planner can't do yet."
    }
}

/// One train the rider could take.
private struct JourneyRow: View {
    let journey: Journey
    let action: () -> Void

    private var leaves: String {
        let minutes = Wording.minutes(journey.board.secondsAway)
        return minutes == 0 ? "Leaves now" : "Leaves in \(Wording.eta(journey.board.secondsAway))"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Capsule()
                    .fill(journey.trip.line.color)
                    .frame(width: 6, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(leaves)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    Text("Train \(journey.trip.trainNumber) to \(journey.trip.destination), \(Wording.eta(journey.duration)) trip")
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

/// The chosen train, from getting on to getting off.
struct JourneyDetail: View {
    let journey: Journey

    @Environment(AppModel.self) private var model

    private var trip: Trip { journey.trip }
    private var color: Color { trip.line.color }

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
            Label("All trains", systemImage: "chevron.left")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title.bold())
                .foregroundStyle(Theme.ink)
            HStack(spacing: 8) {
                LinePill(line: trip.line)
                Text("Train \(trip.trainNumber) to \(trip.destination)")
                    .foregroundStyle(Theme.secondary)
                Spacer(minLength: 8)
                if trip.isRunning {
                    PunctualityLabel(trip: trip).fontWeight(.semibold)
                } else {
                    Text("Timetable").foregroundStyle(Theme.tertiary)
                }
            }
            .font(.subheadline)
        }

        stops
    }

    private var stops: some View {
        let next = trip.calls.firstIndex { !$0.hasDeparted } ?? 0
        let isMoving = trip.stopsTravelled != nil && !journey.hasArrived

        return VStack(spacing: 0) {
            ForEach(Array(zip(journey.calls.indices, journey.calls)), id: \.1.id) { index, call in
                if isMoving && index == next && index > journey.boardIndex {
                    TrainRow(label: "Train \(trip.trainNumber) is here", color: color,
                             behind: color.opacity(0.38)) {
                        model.tab = .map
                    }
                }
                StopRow(
                    station: call.station,
                    detail: detail(for: call, at: index),
                    color: color,
                    isFirst: index == journey.boardIndex,
                    isLast: index == journey.exitIndex,
                    note: note(at: index),
                    hasDeparted: call.hasDeparted || journey.hasArrived
                ) {
                    model.openStation = StationSelection(name: call.station)
                }
            }
        }
        .padding(.vertical, 6)
        .cardStyle()
    }

    private func note(at index: Int) -> String? {
        if index == journey.boardIndex { return "Get on here" }
        if index == journey.exitIndex { return "Get off here" }
        return nil
    }

    private func detail(for call: Call, at index: Int) -> String {
        if journey.hasArrived { return index == journey.exitIndex ? "Arrived" : "Departed" }
        return call.hasDeparted ? "Departed" : Wording.eta(call.secondsAway)
    }
}
