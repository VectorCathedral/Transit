import Foundation

/// One train within a journey: where the rider gets on it and where they get off.
struct Ride: Identifiable, Hashable, Sendable {
    let trip: Trip
    /// Positions of the two stations in `trip.calls`.
    let boardIndex: Int
    let exitIndex: Int
    /// True once the feed has stopped sending this trip because the train reached its last stop.
    private(set) var trainHasFinished = false

    init(trip: Trip, boardIndex: Int, exitIndex: Int) {
        self.trip = trip
        self.boardIndex = boardIndex
        self.exitIndex = exitIndex
    }

    var id: String { "\(trip.id) \(boardIndex) \(exitIndex)" }

    var board: Call { trip.calls[boardIndex] }
    var exit: Call { trip.calls[exitIndex] }

    /// Every stop from getting on to getting off.
    var calls: ArraySlice<Call> { trip.calls[boardIndex...exitIndex] }

    var hasArrived: Bool { trainHasFinished || exit.hasDeparted || exit.secondsAway <= 0 }

    /// The same ride with the latest times. A trip always keeps the same stops.
    func updated(from trips: [Trip]) -> Ride {
        guard let latest = trips.first(where: { $0.id == trip.id }) else {
            var finished = self
            finished.trainHasFinished = true
            return finished
        }
        return Ride(trip: latest, boardIndex: boardIndex, exitIndex: exitIndex)
    }
}

/// A way to get where the rider is going, one train after the other, through any stops on the way.
struct Journey: Identifiable, Hashable, Sendable {
    /// Never empty.
    let rides: [Ride]
    /// Which rides end at a station the rider asked for, in order. The others end in a change.
    let stopEnds: [Int]
    /// Stops the rider reaches after the time they set.
    var lateStops: [LateStop] = []

    struct LateStop: Hashable, Sendable {
        let station: String
        let seconds: TimeInterval
        let from: Date
    }

    var id: String { rides.map(\.id).joined(separator: ", ") }

    var board: Call { rides[0].board }
    var exit: Call { rides[rides.count - 1].exit }

    /// The stops before the last one.
    var stopsOnTheWay: [String] { stopEnds.dropLast().map { rides[$0].exit.station } }

    var changeCount: Int { rides.count - stopEnds.count }

    /// Where the rider changes trains, if they do it once on the way to a single destination.
    var changeStation: String? {
        stopEnds.count == 1 && rides.count == 2 ? rides[0].exit.station : nil
    }

    /// Time from the first train leaving to the last one arriving.
    var duration: TimeInterval { exit.secondsAway - board.secondsAway }

    var hasArrived: Bool { rides[rides.count - 1].hasArrived }

    /// The train the rider is on, or the next one they need.
    var currentRide: Ride { rides.first { !$0.hasArrived } ?? rides[rides.count - 1] }

    func updated(from trips: [Trip]) -> Journey {
        Journey(rides: rides.map { $0.updated(from: trips) }, stopEnds: stopEnds,
                lateStops: lateStops)
    }

    /// True if both leave and arrive in the same minute.
    func looksLike(_ other: Journey) -> Bool {
        Wording.minutes(board.secondsAway) == Wording.minutes(other.board.secondsAway)
            && Wording.minutes(exit.secondsAway) == Wording.minutes(other.exit.secondsAway)
    }

    // MARK: Instructions

    func boardNote(forRide index: Int) -> String {
        staysOn(afterRide: index - 1) ? "Stay on this train" : "Get on here"
    }

    func exitNote(forRide index: Int) -> String {
        guard let stop = stopEnds.firstIndex(of: index) else { return "Change trains here" }
        if index == rides.count - 1 { return "Get off here" }
        return "Stop \(stop + 1), " + (staysOn(afterRide: index) ? "stay on the train" : "get off here")
    }

    /// The train to catch after a stop, while it still has to leave.
    func nextBoard(afterRide index: Int) -> Call? {
        guard stopEnds.dropLast().contains(index), !rides[index + 1].board.hasDeparted,
              !rides[index + 1].hasArrived else { return nil }
        return rides[index + 1].board
    }

    /// Whether the next ride is on the same train.
    private func staysOn(afterRide index: Int) -> Bool {
        rides.indices.contains(index) && rides.indices.contains(index + 1)
            && rides[index].trip.id == rides[index + 1].trip.id
    }
}
