import SwiftUI

/// Every stop on one line, the trains between them and when the next one arrives.
struct LineDetailScreen: View {
    let line: RailLine

    @Environment(AppModel.self) private var model
    @State private var routeID: String?
    @State private var direction = Direction.fromCapeTown

    private var routes: [Route] { RailNetwork.routes(on: line.id) }
    private var route: Route { routes.first { $0.id == routeID } ?? routes[0] }
    private var stations: [String] { route.stations(heading: direction) }

    /// Trips on this line going the chosen way, including other branches that share the track.
    private var trips: [Trip] {
        model.trips.filter { $0.line == line.id && $0.direction == direction }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    LinePill(line: line.id)
                    Text("\(Wording.trains(model.trips.running(on: line.id).count)) running")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                if routes.count > 1 { branches }
                Picker("Direction", selection: $direction) {
                    ForEach(Direction.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                stopList
                WideButton(title: "Show on the map") { model.showOnMap(line.id) }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Theme.background)
        .navigationTitle(line.name)
        .onAppear(perform: startWhereATrainIs)
    }

    private var branches: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(routes) { item in
                    ChipButton(title: item.branchName, isSelected: item.id == route.id) {
                        routeID = item.id
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -16)
    }

    private var stopList: some View {
        VStack(spacing: 0) {
            ForEach(Array(stations.enumerated()), id: \.element) { index, station in
                StopRow(
                    station: station,
                    detail: nextArrival(at: station),
                    color: line.id.color,
                    isFirst: index == 0,
                    isLast: index == stations.count - 1,
                    isHome: station == model.homeStation
                ) {
                    model.openStation = StationSelection(name: station)
                }
                ForEach(trains(leaving: station, at: index)) { trip in
                    TrainRow(label: "Train \(trip.trainNumber) to \(trip.destination)",
                             color: line.id.color) {
                        model.openTrip(trip)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .cardStyle()
    }

    private func nextArrival(at station: String) -> String {
        trips.arrivals(at: station).first.map { Wording.eta($0.secondsAway) } ?? "No train"
    }

    /// Trains currently between this stop and the one after it.
    private func trains(leaving station: String, at index: Int) -> [Trip] {
        guard index + 1 < stations.count else { return [] }
        return trips.filter {
            $0.isRunning && $0.previousCall?.station == station
                && $0.nextCall?.station == stations[index + 1]
        }
    }

    private func startWhereATrainIs() {
        guard routeID == nil else { return }
        let trip = model.leadTrip(on: line.id)
        routeID = trip?.route.id ?? routes[0].id
        direction = trip?.direction ?? .fromCapeTown
    }
}
