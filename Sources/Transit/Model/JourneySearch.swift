import Foundation

/// Finds ways to travel through a list of stations, with one change at most between each pair.
struct JourneySearch {
    /// Two stations next to each other in the plan that no train connects.
    struct Gap: Hashable, Sendable {
        let start: String
        let end: String
    }

    struct Result: Sendable {
        var journeys: [Journey] = []
        /// Why there are no journeys, if there are none.
        var gap: Gap?
    }

    /// The least time the rider gets to walk between two trains.
    static let changeTime: TimeInterval = 120

    /// A trip with a quick way to look up where it stops.
    private struct IndexedTrip {
        let trip: Trip
        let stops: [String: Int]

        func secondsAway(_ index: Int) -> TimeInterval { trip.calls[index].secondsAway }
    }

    private let trips: [IndexedTrip]

    init(trips: [Trip]) {
        self.trips = trips.map { trip in
            var stops: [String: Int] = [:]
            for (index, call) in trip.calls.enumerated() { stops[call.station] = index }
            return IndexedTrip(trip: trip, stops: stops)
        }
    }

    /// Up to four ways to visit the stations in order. They differ in how the rider sets off. From
    /// each stop on, the rider takes whatever reaches the next one soonest.
    func journeys(through stations: [String]) -> Result {
        guard stations.count > 1 else { return Result() }
        var result = Result()
        let first = Gap(start: stations[0], end: stations[1])

        for opening in stretches(from: first.start, to: first.end).prefix(4) {
            var rides = opening
            var stopEnds = [rides.count - 1]
            var gap: Gap?

            for (start, end) in zip(stations.dropFirst(), stations.dropFirst(2)) {
                let last = rides[rides.count - 1]
                guard let next = stretches(from: start, to: end, after: last).first else {
                    gap = Gap(start: start, end: end)
                    break
                }
                rides += next
                stopEnds.append(rides.count - 1)
            }
            if let gap {
                result.gap = result.gap ?? gap
                continue
            }
            let journey = Journey(rides: rides, stopEnds: stopEnds)
            // Two ways with the same times on screen would look like a mistake.
            if !result.journeys.contains(where: { $0.looksLike(journey) }) {
                result.journeys.append(journey)
            }
        }
        if result.journeys.isEmpty, result.gap == nil { result.gap = first }
        return result
    }

    /// Ways to get between two stations, soonest arrival first. With `previous`, only trains that
    /// can be caught after that ride count. Staying on the same train needs no time to change.
    private func stretches(from start: String, to end: String, after previous: Ride? = nil) -> [[Ride]] {
        guard start != end else { return [] }
        var found: [[Ride]] = []
        // Only the soonest arrival matters after the first stretch, so anything later is skipped.
        var soonest = TimeInterval.infinity
        func isTooLate(_ seconds: TimeInterval) -> Bool { previous != nil && seconds > soonest }

        for first in trips {
            guard let board = first.stops[start], !first.trip.calls[board].hasDeparted else { continue }
            let leaves = first.secondsAway(board)
            if let previous {
                let margin = first.trip.id == previous.trip.id ? 0 : Self.changeTime
                if leaves < previous.exit.secondsAway + margin { continue }
            }
            if isTooLate(leaves) { continue }

            if let exit = first.stops[end], exit > board {
                soonest = min(soonest, first.secondsAway(exit))
                found.append([Ride(trip: first.trip, boardIndex: board, exitIndex: exit)])
                continue
            }
            for second in trips where second.trip.id != first.trip.id {
                guard let last = second.stops[end], last > 0, !isTooLate(second.secondsAway(last)),
                      second.secondsAway(last) > leaves else { continue }
                // Change at the first station where the second train can still be caught.
                for exit in first.trip.calls.indices where exit > board {
                    guard let change = second.stops[first.trip.calls[exit].station], change < last,
                          second.secondsAway(change) >= first.secondsAway(exit) + Self.changeTime
                    else { continue }
                    soonest = min(soonest, second.secondsAway(last))
                    found.append([Ride(trip: first.trip, boardIndex: board, exitIndex: exit),
                                  Ride(trip: second.trip, boardIndex: change, exitIndex: last)])
                    break
                }
            }
        }

        // Soonest arrival first, then fewest changes, then the one that lets the rider leave latest.
        found.sort { a, b in
            let (endA, endB) = (a[a.count - 1].exit.secondsAway, b[b.count - 1].exit.secondsAway)
            if endA != endB { return endA < endB }
            if a.count != b.count { return a.count < b.count }
            return a[0].board.secondsAway > b[0].board.secondsAway
        }
        // Several ways of catching the same last train are really one option.
        var lastTrains = Set<String>()
        return found.filter { lastTrains.insert($0[$0.count - 1].trip.id).inserted }
    }
}
