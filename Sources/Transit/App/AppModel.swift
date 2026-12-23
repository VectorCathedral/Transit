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

/// What the rider is picking a station for.
enum StationChoice: String, Identifiable, Sendable {
    case home, tripStart, tripEnd

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Choose your stop"
        case .tripStart: "Where are you starting?"
        case .tripEnd: "Where are you going?"
        }
    }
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
    var choosing: StationChoice?
    var isShowingSampleInfo = false
    var openStation: StationSelection?

    /// The rider's own station, remembered between launches.
    var homeStation: String {
        didSet {
            UserDefaults.standard.set(homeStation, forKey: "homeStation")
            followedTripID = nil
            // The trip starts at the rider's stop unless they picked another station.
            if chosenStart == nil { journey = nil }
        }
    }

    // MARK: Trip planner

    /// Where the trip starts, if it isn't the rider's own stop.
    private var chosenStart: String?
    /// Where the rider is going. Nil when no trip is being planned.
    private(set) var tripEnd: String?
    /// The way of getting there that the rider picked.
    private(set) var journey: Journey?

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
            updateJourney()
            status = .ready
        } catch {
            // Keep the last known trips on screen and say that they may be old.
            status = .offline
        }
    }

    /// Follows a train the rider tapped, in place of any trip they were planning.
    func follow(_ trip: Trip) {
        clearTrip()
        track(trip)
    }

    private func track(_ trip: Trip) {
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
        journey = nil
    }

    // MARK: Planning a trip

    var tripStart: String { chosenStart ?? homeStation }

    /// Ways to make the trip being planned, soonest arrival first.
    var journeyOptions: [Journey] {
        guard let tripEnd else { return [] }
        return trips.journeys(from: tripStart, to: tripEnd)
    }

    /// The station picked so far, so the list can tick it.
    func station(for choice: StationChoice) -> String? {
        switch choice {
        case .home: homeStation
        case .tripStart: tripStart
        case .tripEnd: tripEnd
        }
    }

    func choose(_ station: String, for choice: StationChoice) {
        switch choice {
        case .home:
            homeStation = station
        case .tripStart:
            chosenStart = station
            journey = nil
        case .tripEnd:
            tripEnd = station
            journey = nil
        }
    }

    /// Picks a way to get there and follows its first train on the map too.
    func start(_ journey: Journey) {
        self.journey = journey
        track(journey.currentRide.trip)
    }

    /// Brings the journey up to date, and moves on to the second train once the first is done.
    private func updateJourney() {
        guard let latest = journey?.updated(from: trips) else { return }
        journey = latest
        if !latest.hasArrived, latest.currentRide.trip.id != followedTripID {
            track(latest.currentRide.trip)
        }
    }

    /// Goes back to the list of ways to get there.
    func leaveJourney() {
        journey = nil
        followedTripID = nil
    }

    func reverseTrip() {
        guard let end = tripEnd else { return }
        tripEnd = tripStart
        chosenStart = end
        journey = nil
    }

    func clearTrip() {
        chosenStart = nil
        tripEnd = nil
        journey = nil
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
