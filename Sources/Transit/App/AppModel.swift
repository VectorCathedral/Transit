import Foundation
import Observation

enum AppTab: Hashable, Sendable {
    case map, lines, trip
}

/// A station whose details are open in a sheet.
struct StationSelection: Identifiable, Equatable, Sendable {
    let name: String
    var id: String { name }
}

/// Everything the screens share: the latest trips and the rider's choices.
@MainActor
@Observable
final class AppModel {
    enum Status: Equatable {
        case loading, ready, offline
    }

    private(set) var trips: [Trip] = []
    private(set) var status: Status = .loading

    var tab: AppTab = .map
    /// Shows one line on the map and fades the rest. Nil shows them all.
    var lineFilter: LineID?
    /// Limits arrivals to one direction. Nil shows both.
    var directionFilter: Direction?

    // Which sheet is open, if any.
    var isChoosingStop = false
    var isShowingSampleInfo = false
    var openStation: StationSelection?

    /// The rider's own station, remembered between launches.
    var homeStation: String {
        didSet {
            UserDefaults.standard.set(homeStation, forKey: "homeStation")
            followedTripID = nil
        }
    }

    /// The train the rider picked. Nil follows the next one to their stop.
    private(set) var followedTripID: String?

    var sampleSpeed: Double = 10 {
        didSet {
            let speed = sampleSpeed
            Task { [feed] in await (feed as? SampleFeed)?.setSpeed(speed) }
        }
    }

    private let feed: any TrainFeed

    init(feed: (any TrainFeed)? = nil) {
        self.feed = feed ?? SampleFeed(speed: 10)
        let saved = UserDefaults.standard.string(forKey: "homeStation")
        homeStation = saved.flatMap { RailNetwork.stations.contains($0) ? $0 : nil } ?? "Claremont"
    }

    var isSample: Bool { feed is SampleFeed }

    /// Keeps the trips up to date for as long as the app is open.
    func run() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(for: feed.refreshInterval)
        }
    }

    func refresh() async {
        do {
            trips = try await feed.trips()
            status = .ready
        } catch {
            // Keep the last known trips on screen and say that they may be old.
            status = .offline
        }
    }

    func follow(_ trip: Trip) {
        followedTripID = trip.id
        if let lineFilter, lineFilter != trip.line { self.lineFilter = nil }
    }

    /// Opens the train's stop-by-stop screen.
    func openTrip(_ trip: Trip) {
        follow(trip)
        openStation = nil
        tab = .trip
    }

    func showOnMap(_ line: LineID) {
        lineFilter = line
        tab = .map
    }

    /// The train to show first when a line is opened, so the screen never starts out empty.
    func leadTrip(on line: LineID) -> Trip? {
        if let focusTrip, focusTrip.line == line { return focusTrip }
        return trips.running(on: line).first
    }

    func followNextTrain() {
        followedTripID = nil
    }

    var isFollowingChosenTrain: Bool {
        followedTripID != nil && followedTripID == focusTrip?.id
    }

    /// The train in the bottom card and on the Trip tab.
    var focusTrip: Trip? {
        if let followedTripID, let chosen = trips.first(where: { $0.id == followedTripID }) {
            return chosen
        }
        return arrivals.first?.trip
    }

    /// Trains on their way to the rider's stop, soonest first.
    var arrivals: [Arrival] {
        trips.arrivals(at: homeStation, heading: directionFilter, boardable: true)
    }

    /// The station the focus trip counts down to: the rider's stop if the train still has
    /// to call there, otherwise the train's next stop.
    var focusTarget: Call? {
        guard let trip = focusTrip else { return nil }
        return trip.calls.first { $0.station == homeStation && !$0.hasDeparted } ?? trip.nextCall
    }
}
