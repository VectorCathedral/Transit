import SwiftUI

/// Where the trip starts, stops on the way and ends.
struct TripEndsCard: View {
    @Environment(AppModel.self) private var model

    private var hasExtraStops: Bool { model.destinations.count > 1 }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                row(label: "From", station: model.tripStart, isEnd: false, choice: .tripStart)
                if model.destinations.isEmpty {
                    Divider().overlay(Theme.rule)
                    row(label: "Where to?", station: nil, isEnd: true, choice: .destination(0))
                }
                ForEach(Array(model.destinations.enumerated()), id: \.offset) { index, station in
                    Divider().overlay(Theme.rule)
                    HStack(spacing: 0) {
                        row(label: label(at: index), station: station,
                            isEnd: index == model.destinations.count - 1, choice: .destination(index))
                        if hasExtraStops {
                            iconButton("xmark", label: "Remove \(station)") {
                                model.removeDestination(at: index)
                            }
                        }
                    }
                }
                if model.canAddStop {
                    Divider().overlay(Theme.rule)
                    addButton
                }
            }
            if !model.destinations.isEmpty {
                VStack(spacing: 0) {
                    iconButton("arrow.up.arrow.down", label: "Reverse the trip") {
                        model.reverseTrip()
                    }
                    if !hasExtraStops {
                        iconButton("xmark", label: "Clear the trip") {
                            model.clearTrip()
                        }
                    }
                }
                .padding(.trailing, 6)
            }
        }
        .cardStyle()
    }

    private func label(at index: Int) -> String {
        if !hasExtraStops { return "Where to?" }
        return index == model.destinations.count - 1 ? "Last stop" : "Stop \(index + 1)"
    }

    private var addButton: some View {
        Button {
            model.choosing = .extraStop
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 22)
                Text("Add a stop")
                    .font(.callout.weight(.bold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func row(label: String, station: String?, isEnd: Bool, choice: StationChoice) -> some View {
        Button {
            model.choosing = choice
        } label: {
            HStack(spacing: 14) {
                marker(isEnd: isEnd)
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(label)
                        .font(.footnote)
                        .foregroundStyle(Theme.tertiary)
                    Text(station ?? "Choose a station")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(station == nil ? Theme.tertiary : Theme.ink)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 16)
            .frame(minHeight: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func marker(isEnd: Bool) -> some View {
        if isEnd {
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Theme.ink)
        } else {
            Circle().strokeBorder(Theme.ink, lineWidth: 3.5)
        }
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
        if let station = model.repeatedStation {
            return model.destinations.count == 1
                ? "You're already there. Choose a different station."
                : "\(station) is in your trip twice in a row. Change or remove one of them."
        }
        guard let gap = model.journeyGap else { return "Finding trains" }
        return "No trains can get you from \(gap.start) to \(gap.end) at the moment, even with a change."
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
        let route: String
        if !journey.stopsOnTheWay.isEmpty {
            let changes = Wording.changes(journey.changeCount)
            route = changes.prefix(1).uppercased() + changes.dropFirst()
        } else if let station = journey.changeStation {
            route = "Change at \(station)"
        } else {
            route = "Direct on train \(journey.rides[0].trip.trainNumber)"
        }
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
        let action = journey.stopsOnTheWay.isEmpty ? "Get off at" : "Reach"
        return "\(action) \(journey.exit.station) \(time)"
    }

    private var summary: String {
        if !journey.stopsOnTheWay.isEmpty {
            let stops = journey.stopsOnTheWay.joined(separator: ", ")
            return "Via \(stops), with \(Wording.changes(journey.changeCount))"
        }
        return journey.changeStation.map { "One change, at \($0)" } ?? "Direct, no changes"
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
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
        }

        ForEach(Array(journey.rides.enumerated()), id: \.element.id) { index, ride in
            RideCard(ride: ride, boardNote: journey.boardNote(forRide: index),
                     exitNote: journey.exitNote(forRide: index))
        }
    }
}

/// One train of the journey, from getting on to getting off.
private struct RideCard: View {
    let ride: Ride
    /// What to do at the first and last station, such as "Change trains here".
    let boardNote: String
    let exitNote: String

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
        if index == ride.boardIndex { return boardNote }
        if index == ride.exitIndex { return exitNote }
        return nil
    }

    private func detail(for call: Call, at index: Int) -> String {
        if ride.hasArrived { return index == ride.exitIndex ? "Arrived" : "Departed" }
        return call.hasDeparted ? "Departed" : Wording.eta(call.secondsAway)
    }
}
