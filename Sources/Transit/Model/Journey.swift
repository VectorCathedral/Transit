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

/// A way to get from one station to another: one train, or two with a change between them.
struct Journey: Identifiable, Hashable, Sendable {
    /// Never empty.
    let rides: [Ride]

    var id: String { rides.map(\.id).joined(separator: ", ") }

    var board: Call { rides[0].board }
    var exit: Call { rides[rides.count - 1].exit }

    /// Where the rider changes trains, if they have to.
    var changeStation: String? { rides.count > 1 ? rides[0].exit.station : nil }

    /// Time from the first train leaving to the last one arriving.
    var duration: TimeInterval { exit.secondsAway - board.secondsAway }

    var hasArrived: Bool { rides[rides.count - 1].hasArrived }

    /// The train the rider is on, or the next one they need.
    var currentRide: Ride { rides.first { !$0.hasArrived } ?? rides[rides.count - 1] }

    func updated(from trips: [Trip]) -> Journey {
        Journey(rides: rides.map { $0.updated(from: trips) })
    }
}

extension Array where Element == Trip {
    /// The best ways to get between two stations with one change at most, earliest arrival first.
    /// `changeTime` is the least time the rider gets to walk between two trains.
    func journeys(from start: String, to end: String, changeTime: TimeInterval = 120,
                  limit: Int = 4) -> [Journey] {
        guard start != end else { return [] }
        var found: [Journey] = []

        // Every train that stops at the destination, with a quick way to look up its stops.
        let arriving = compactMap { trip -> (trip: Trip, exit: Int, stops: [String: Int])? in
            guard let exit = trip.calls.firstIndex(where: { $0.station == end }), exit > 0 else { return nil }
            let stops = Dictionary(uniqueKeysWithValues: trip.calls.enumerated().map { ($1.station, $0) })
            return (trip, exit, stops)
        }

        for first in self {
            guard let board = first.calls.firstIndex(where: { $0.station == start }),
                  !first.calls[board].hasDeparted else { continue }

            if let exit = first.calls.firstIndex(where: { $0.station == end }), exit > board {
                found.append(Journey(rides: [Ride(trip: first, boardIndex: board, exitIndex: exit)]))
                continue
            }
            for second in arriving where second.trip.id != first.id {
                // Change at the first station where the second train can still be caught.
                for exit in first.calls.indices where exit > board {
                    guard let change = second.stops[first.calls[exit].station], change < second.exit,
                          second.trip.calls[change].secondsAway >= first.calls[exit].secondsAway + changeTime
                    else { continue }
                    found.append(Journey(rides: [
                        Ride(trip: first, boardIndex: board, exitIndex: exit),
                        Ride(trip: second.trip, boardIndex: change, exitIndex: second.exit),
                    ]))
                    break
                }
            }
        }

        // Soonest arrival first, then fewest changes, then the one that lets the rider leave latest.
        found.sort {
            if $0.exit.secondsAway != $1.exit.secondsAway { return $0.exit.secondsAway < $1.exit.secondsAway }
            if $0.rides.count != $1.rides.count { return $0.rides.count < $1.rides.count }
            return $0.board.secondsAway > $1.board.secondsAway
        }
        // Several ways of catching the same last train are really one option.
        var lastTrains = Set<String>()
        let options = found.filter { lastTrains.insert($0.rides[$0.rides.count - 1].trip.id).inserted }
        return [Journey](options.prefix(limit))
    }
}
