import Foundation

/// One stop on a trip and how far away the train is from it.
struct Call: Identifiable, Hashable, Sendable {
    let station: String
    /// Seconds until the train arrives. Zero or less once it has arrived.
    let secondsAway: TimeInterval
    let hasDeparted: Bool

    var id: String { station }
}

/// One journey of one train in one direction: the Trip table in the database.
struct Trip: Identifiable, Hashable, Sendable {
    let id: String
    let trainNumber: Int
    let route: Route
    let direction: Direction
    /// False while the trip is only on the timetable and hasn't left yet.
    let isRunning: Bool
    /// Every stop, in the order this train reaches them.
    let calls: [Call]
    /// How far the train is from its previous stop (0) to its next stop (1).
    let progress: Double
    /// Seconds since the box on the train last reported its position.
    let reportAge: TimeInterval
    let minutesLate: Int

    var line: LineID { route.line }
    var destination: String { route.destination(heading: direction) }

    /// The stop the train is heading for, or standing at.
    var nextCall: Call? { calls.first { !$0.hasDeparted } }

    /// The stop the train left most recently.
    var previousCall: Call? { calls.last { $0.hasDeparted } }

    var signal: Signal { Signal(reportAge: reportAge) }

    /// Where the train is, counted in stops: 4.5 is halfway between stops 4 and 5.
    /// Nil before it sets off.
    var stopsTravelled: Double? {
        guard isRunning, let next = calls.firstIndex(where: { !$0.hasDeparted }), next > 0 else {
            return nil
        }
        return Double(next - 1) + progress
    }

    /// The handful of stops drawn in the bottom card: the last few before the rider's stop,
    /// or the next few if the train isn't going there.
    func stripStops(towards station: String, count: Int = 5) -> Range<Int> {
        let next = calls.firstIndex { !$0.hasDeparted } ?? calls.count - 1
        if let target = calls.firstIndex(where: { $0.station == station }), target >= next {
            return Swift.max(0, target - count + 1)..<(target + 1)
        }
        let start = Swift.max(0, next - 1)
        return start..<Swift.min(calls.count, start + count)
    }

    /// Seconds until this train reaches a station, or nil if it won't.
    func secondsAway(from station: String) -> TimeInterval? {
        guard let call = calls.first(where: { $0.station == station }), !call.hasDeparted else {
            return nil
        }
        return call.secondsAway
    }
}

/// Whether the box on the train is still talking to the server.
enum Signal: Hashable, Sendable {
    case live
    case quiet(minutes: Int)

    /// A box reports every few seconds, so a full minute of silence is unusual.
    static let quietAfter: TimeInterval = 60

    init(reportAge: TimeInterval) {
        self = reportAge < Signal.quietAfter ? .live : .quiet(minutes: Int(reportAge / 60))
    }
}

/// A train on its way to one particular station.
struct Arrival: Identifiable, Hashable, Sendable {
    let trip: Trip
    let station: String
    let secondsAway: TimeInterval

    var id: String { trip.id }
}

extension Array where Element == Trip {
    var running: [Trip] { filter(\.isRunning) }

    func running(on line: LineID) -> [Trip] {
        filter { $0.isRunning && $0.line == line }
    }

    /// Trains still to come at a station, soonest first.
    /// Trips that end at the station are left out when `boardable` is true,
    /// because nobody can board a train that is about to terminate.
    func arrivals(at station: String, heading direction: Direction? = nil, boardable: Bool = false) -> [Arrival] {
        compactMap { trip -> Arrival? in
            if let direction, trip.direction != direction { return nil }
            if boardable, trip.destination == station { return nil }
            guard let seconds = trip.secondsAway(from: station) else { return nil }
            return Arrival(trip: trip, station: station, secondsAway: seconds)
        }
        .sorted { $0.secondsAway < $1.secondsAway }
    }
}
