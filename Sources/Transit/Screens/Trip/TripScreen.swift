import SwiftUI

/// The trip planner, with one train stop by stop underneath until a destination is chosen.
struct TripScreen: View {
    @Environment(AppModel.self) private var model
    @State private var showsEarlierStops = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Trip")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                    if model.isSample { sampleClock }
                }
                .padding(.top, 8)

                if model.status == .offline { OfflineBanner() }

                TripEndsCard()

                if let journey = model.journey {
                    JourneyDetail(journey: journey)
                } else if !model.destinations.isEmpty {
                    JourneyList()
                } else if let trip = model.focusTrip {
                    header(for: trip)
                    stops(of: trip)
                } else {
                    ContentUnavailableView(
                        "No train to follow", systemImage: "tram",
                        description: Text("When a train is heading for \(model.homeStation), it shows up here.")
                    )
                    .padding(.top, 60)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Theme.background)
        .onChange(of: model.focusTrip?.id) { showsEarlierStops = false }
    }

    private var sampleClock: some View {
        Button {
            model.isShowingSampleInfo = true
        } label: {
            Text("Sample time \(Wording.clock(model.now))")
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.secondary)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows how fast the sample runs")
    }

    private func header(for trip: Trip) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("To \(trip.destination)")
                .font(.title.bold())
                .foregroundStyle(Theme.ink)
            HStack(spacing: 8) {
                LinePill(line: trip.line)
                Text("\(RailNetwork.line(trip.line).name), train \(trip.trainNumber)")
                    .foregroundStyle(Theme.secondary)
                Spacer(minLength: 8)
                if trip.isRunning {
                    PunctualityLabel(trip: trip).fontWeight(.semibold)
                }
            }
            .font(.subheadline)
            Text((model.isSample ? "Sample data. " : "") + Wording.lastReport(trip))
                .font(.footnote)
                .foregroundStyle(Theme.tertiary)
        }
    }

    private func stops(of trip: Trip) -> some View {
        let color = trip.line.color
        let next = trip.calls.firstIndex { !$0.hasDeparted } ?? 0
        let isMoving = trip.stopsTravelled != nil
        // Start at the stop it has just left, unless the rider asks for the earlier ones.
        let start = showsEarlierStops ? 0 : max(0, next - 1)

        return VStack(spacing: 0) {
            if start > 0 {
                Button {
                    withAnimation(.snappy) { showsEarlierStops = true }
                } label: {
                    HStack(spacing: 0) {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .foregroundStyle(color.opacity(0.5))
                            .frame(width: 52)
                        Text("Show \(start) earlier \(start == 1 ? "stop" : "stops")")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.secondary)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ForEach(Array(trip.calls.enumerated().dropFirst(start)), id: \.element.id) { index, call in
                if isMoving && index == next {
                    TrainRow(label: trainLabel(trip, at: call), color: color, behind: color.opacity(0.38)) {
                        model.tab = .map
                    }
                }
                StopRow(
                    station: call.station,
                    detail: call.hasDeparted ? "Departed" : Wording.eta(call.secondsAway),
                    color: color,
                    isFirst: index == 0,
                    isLast: index == trip.calls.count - 1,
                    isHome: call.station == model.homeStation && !call.hasDeparted,
                    hasDeparted: call.hasDeparted
                ) {
                    model.openStation = StationSelection(name: call.station)
                }
            }
        }
        .padding(.vertical, 6)
        .cardStyle()
    }

    private func trainLabel(_ trip: Trip, at call: Call) -> String {
        call.secondsAway <= 0
            ? "Train \(trip.trainNumber) is at \(call.station)"
            : "Train \(trip.trainNumber) is here"
    }
}
