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
enum StationChoice: Identifiable, Hashable, Sendable {
    case home, tripStart
    /// One of the places the trip goes to, counted from 0.
    case destination(Int)
    case extraStop

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Choose your stop"
        case .tripStart: "Where are you starting?"
        case .destination: "Where are you going?"
        case .extraStop: "Add a stop"
        }
    }
}

/// A stop whose times are open in a sheet.
struct StopTimeEditor: Identifiable, Sendable {
    /// Its position in the trip's destinations.
    let index: Int
    let station: String
    let time: StopTime
    /// The times to start the pickers at.
    let from: Date
    let until: Date

    var id: Int { index }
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
    /// The feed's clock at the last update.
    private(set) var now = Date()

    var tab: AppTab = .map
    /// Shows one line on the map and fades the rest. Nil shows them all.
    var lineFilter: LineID?
    /// Limits arrivals to one direction. Nil shows both.
    var directionFilter: Direction?

    // Which sheet is open, if any.
    var choosing: StationChoice?
    var isShowingSampleInfo = false
    var openStation: StationSelection?
    var stopTimeEditor: StopTimeEditor?

    /// The rider's own station, remembered between launches.
    var homeStation: String {
        didSet {
            UserDefaults.standard.set(homeStation, forKey: "homeStation")
            followedTripID = nil
            // The trip starts at the rider's stop unless they picked another station.
            if chosenStart == nil { replan() }
        }
    }

    // MARK: Trip planner

    /// Where the trip starts, if it isn't the rider's own stop.
    private var chosenStart: String?
    /// Where the rider is going, in order. The last one is where the trip ends. Empty when no trip
    /// is being planned.
    private(set) var destinations: [Destination] = []
    static let maximumDestinations = 5
    /// Ways to make the trip, soonest arrival first.
    private(set) var journeyOptions: [Journey] = []
    /// Why there are no options, if there are none.
    private(set) var journeyProblem: JourneySearch.Problem?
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
            let update = try await feed.update(ahead: planLength)
            trips = update.trips
            now = update.time
            updateJourney()
            findJourneys()
            status = .ready
        } catch {
            // Keep the last known trips on screen and say that they may be old.
            status = .offline
        }
    }

    /// How far ahead the plan needs trips. Allows four hours to reach each place, on top of the
    /// time spent at the stops.
    private var planLength: TimeInterval {
        var length = Double(max(1, destinations.count)) * 4 * 3600
        for stop in destinations.dropLast() {
            switch stop.time {
            case .passingThrough: break
            case .atLeast(let minutes): length += Double(minutes) * 60
            case .window(_, let until): length = max(length, until.timeIntervalSince(now) + 4 * 3600 * Double(destinations.count))
            }
        }
        return length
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
        findJourneys()
    }

    // MARK: Planning a trip

    var tripStart: String { chosenStart ?? homeStation }

    /// Every station in the plan, from start to end.
    private var tripStations: [String] { [tripStart] + destinations.map(\.station) }

    /// A station that comes twice in a row, which can't be planned.
    var repeatedStation: String? {
        zip(tripStations, tripStations.dropFirst()).first { $0 == $1 }?.0
    }

    var canAddStop: Bool {
        !destinations.isEmpty && destinations.count < Self.maximumDestinations
    }

    private func findJourneys() {
        guard !destinations.isEmpty, journey == nil, repeatedStation == nil else {
            journeyOptions = []
            journeyProblem = nil
            return
        }
        let result = JourneySearch(trips: trips, now: now).journeys(from: tripStart, to: destinations)
        journeyOptions = result.journeys
        journeyProblem = result.problem
    }

    /// Starts over after the plan changed, with enough trips for its new length.
    private func replan() {
        journey = nil
        findJourneys()
        Task { await refresh() }
    }

    /// The station picked so far, so the list can tick it.
    func station(for choice: StationChoice) -> String? {
        switch choice {
        case .home: homeStation
        case .tripStart: tripStart
        case .destination(let index): destinations.indices.contains(index) ? destinations[index].station : nil
        case .extraStop: nil
        }
    }

    func choose(_ station: String, for choice: StationChoice) {
        switch choice {
        case .home:
            homeStation = station
        case .tripStart:
            chosenStart = station
            replan()
        case .destination(let index):
            if destinations.indices.contains(index) {
                destinations[index].station = station
            } else {
                destinations.append(Destination(station: station))
            }
            replan()
        case .extraStop:
            guard canAddStop else { return }
            destinations.append(Destination(station: station))
            replan()
        }
    }

    /// Picks a way to get there and follows its first train on the map too.
    func start(_ journey: Journey) {
        self.journey = journey
        track(journey.currentRide.trip)
    }

    /// Brings the journey up to date, and moves on to the next train once one is done.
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
        findJourneys()
    }

    // MARK: Time at a stop

    /// Whether the rider set times at a stop. The planner then shows times instead of countdowns.
    var usesClock: Bool { destinations.dropLast().contains { $0.time.isWindow } }

    func clock(_ call: Call) -> String {
        Wording.clock(now.addingTimeInterval(call.secondsAway), today: now)
    }

    func editTime(at index: Int) {
        guard destinations.indices.contains(index) else { return }
        let stop = destinations[index]
        // Suggest an hour from now, starting on a quarter of an hour.
        let quarter: TimeInterval = 15 * 60
        var from = Date(timeIntervalSince1970: (now.timeIntervalSince1970 / quarter).rounded(.up) * quarter + 3600)
        var until = from.addingTimeInterval(3600)
        if !Calendar.current.isDate(until, inSameDayAs: from) {
            until = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: from) ?? until
        }
        if case .window(let start, let end) = stop.time { (from, until) = (start, end) }
        stopTimeEditor = StopTimeEditor(index: index, station: stop.station, time: stop.time,
                                        from: from, until: until)
    }

    /// Returns false if the second time isn't later than the first.
    func setTimes(from: Date, until: Date, at index: Int) -> Bool {
        guard let time = StopTime.window(from: from, until: until, after: now) else { return false }
        setTime(time, at: index)
        return true
    }

    func setTime(_ time: StopTime, at index: Int) {
        guard destinations.indices.contains(index) else { return }
        destinations[index].time = time
        replan()
    }

    func removeDestination(at index: Int) {
        guard destinations.indices.contains(index) else { return }
        destinations.remove(at: index)
        replan()
    }

    func reverseTrip() {
        guard !destinations.isEmpty else { return }
        // Each stop keeps its times. The place the trip started from has none.
        let stops = [Destination(station: tripStart)] + destinations
        chosenStart = stops[stops.count - 1].station
        destinations = stops.dropLast().reversed()
        replan()
    }

    func clearTrip() {
        chosenStart = nil
        destinations = []
        journey = nil
        findJourneys()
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
