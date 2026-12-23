import Foundation

/// Eleven simulated trains that shuttle up and down their routes.
actor SampleFeed: TrainFeed {
    nonisolated let refreshInterval: Duration = .seconds(1)

    /// How much faster than real life the sample runs.
    private var speed: Double
    private var elapsed: TimeInterval = 0
    private var lastTick: Date?
    private let startedAt = Date()

    init(speed: Double) {
        self.speed = speed
    }

    func setSpeed(_ newSpeed: Double) {
        advance()
        speed = newSpeed
    }

    func update(ahead seconds: TimeInterval) -> FeedUpdate {
        advance()
        let trips = SampleTrain.all.flatMap {
            $0.trips(elapsed: elapsed, wallClock: Date().timeIntervalSince(startedAt), ahead: seconds)
        }
        return FeedUpdate(time: startedAt.addingTimeInterval(elapsed), trips: trips)
    }

    private func advance() {
        let now = Date()
        if let lastTick { elapsed += now.timeIntervalSince(lastTick) * speed }
        lastTick = now
    }
}

/// One simulated train and where it starts.
struct SampleTrain: Sendable {
    let number: Int
    let routeID: String
    let direction: Direction
    /// The station it is approaching when the app opens, and how many seconds away it is.
    let approaching: String
    let seconds: TimeInterval
    var minutesLate = 0
    /// True for the train whose box has stopped reporting.
    var isQuiet = false

    static let all: [SampleTrain] = [
        SampleTrain(number: 1, routeID: "simons-town", direction: .toCapeTown, approaching: "Wynberg", seconds: 70),
        SampleTrain(number: 2, routeID: "simons-town", direction: .fromCapeTown, approaching: "Rosebank", seconds: 51, minutesLate: 3),
        SampleTrain(number: 3, routeID: "simons-town", direction: .fromCapeTown, approaching: "St. James", seconds: 44),
        SampleTrain(number: 4, routeID: "retreat", direction: .fromCapeTown, approaching: "Wetton", seconds: 50, minutesLate: 6),
        SampleTrain(number: 5, routeID: "retreat", direction: .toCapeTown, approaching: "Ottery", seconds: 30),
        SampleTrain(number: 6, routeID: "kapteinsklip", direction: .fromCapeTown, approaching: "Heideveld", seconds: 50, minutesLate: 2),
        SampleTrain(number: 7, routeID: "chris-hani", direction: .toCapeTown, approaching: "Mandalay", seconds: 44, minutesLate: 11),
        SampleTrain(number: 8, routeID: "wellington", direction: .fromCapeTown, approaching: "Vasco", seconds: 44),
        SampleTrain(number: 9, routeID: "bellville-monte-vista", direction: .toCapeTown, approaching: "Century City", seconds: 44, minutesLate: 4),
        SampleTrain(number: 10, routeID: "strand", direction: .fromCapeTown, approaching: "Firgrove", seconds: 44),
        SampleTrain(number: 11, routeID: "worcester", direction: .fromCapeTown, approaching: "Gouda", seconds: 200, minutesLate: 8, isQuiet: true),
    ]

    /// Time spent standing at each station.
    static let dwell: TimeInterval = 20
    /// Time between arriving at the end of the line and setting off back.
    static let turnaround: TimeInterval = 8 * 60

    private static let outerStations: Set<String> = Set(
        RailNetwork.routes(on: .outer).flatMap(\.stations)
    ).subtracting(RailNetwork.routes(on: .northern).flatMap(\.stations))

    /// Moving time between two neighbours. Outer stations are much further apart.
    static func travelTime(_ a: String, _ b: String) -> TimeInterval {
        outerStations.contains(a) || outerStations.contains(b) ? 400 : 88
    }

    /// The trip this train is on, and the ones after it.
    func trips(elapsed: TimeInterval, wallClock: TimeInterval, ahead: TimeInterval) -> [Trip] {
        let route = RailNetwork.route(routeID)
        let runLength = Self.arrivals(along: route.stations).last ?? 0
        let halfCycle = runLength + Self.turnaround

        // Work out how far into its first run the train already was at the start.
        let firstStops = route.stations(heading: direction)
        let firstArrivals = Self.arrivals(along: firstStops)
        let index = firstStops.firstIndex(of: approaching) ?? 1
        let total = firstArrivals[index] - seconds + elapsed

        let run = Int(total / halfCycle)
        let intoRun = total - Double(run) * halfCycle
        let hasFinished = intoRun >= runLength
        let first = hasFinished ? run + 1 : run

        // At least five, so that a slow train still comes back the same way.
        let count = max(5, Int((ahead / halfCycle).rounded(.up)) + 1)
        return (first..<first + count).map { number in
            makeTrip(route: route, run: number, clock: total - Double(number) * halfCycle,
                     wallClock: wallClock)
        }
    }

    private func makeTrip(route: Route, run: Int, clock: TimeInterval, wallClock: TimeInterval) -> Trip {
        let heading = run.isMultiple(of: 2) ? direction : direction.reversed
        let stops = route.stations(heading: heading)
        let arrivals = Self.arrivals(along: stops)

        let calls = stops.indices.map { i -> Call in
            // The first stop has no arrival, so count down to the departure instead.
            let leaves = i == 0 ? 0 : arrivals[i] + Self.dwell
            return Call(station: stops[i], secondsAway: arrivals[i] - clock,
                        hasDeparted: i < stops.count - 1 && clock >= leaves)
        }

        var progress = 0.0
        if let next = calls.firstIndex(where: { !$0.hasDeparted }), next > 0 {
            let moving = Self.travelTime(stops[next - 1], stops[next])
            progress = min(max(1 - calls[next].secondsAway / moving, 0), 1)
        }

        return Trip(
            id: "\(number)-\(run)",
            trainNumber: number,
            route: route,
            direction: heading,
            isRunning: clock >= 0,
            calls: calls,
            progress: progress,
            reportAge: isQuiet
                ? 245 + wallClock.truncatingRemainder(dividingBy: 180)
                : (wallClock + Double(number) * 1.7).truncatingRemainder(dividingBy: 15),
            minutesLate: minutesLate
        )
    }

    /// Seconds from setting off to reaching each stop.
    static func arrivals(along stops: [String]) -> [TimeInterval] {
        var result: [TimeInterval] = [0]
        for (a, b) in zip(stops, stops.dropFirst()) {
            let standing = result.count == 1 ? 0 : dwell
            result.append(result[result.count - 1] + standing + travelTime(a, b))
        }
        return result
    }
}
