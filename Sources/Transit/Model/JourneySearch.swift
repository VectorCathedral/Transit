import Foundation

/// Finds ways to travel through a list of places, with one change at most between each pair.
struct JourneySearch {
    /// Why there is no way to make the trip.
    enum Problem: Hashable, Sendable {
        /// No train connects these two stations.
        case noTrains(start: String, end: String)
        /// The rider would only get there after the time they want to leave again.
        case tooLate(station: String, arrival: Date, until: Date)
    }

    struct Result: Sendable {
        var journeys: [Journey] = []
        /// Set when there are no journeys.
        var problem: Problem?
    }

    /// The least time the rider gets to walk between two trains.
    static let changeTime: TimeInterval = 120
    /// How long before a set time the rider would leave, if there is any train by then.
    private static let earliestStart: TimeInterval = 4 * 3600

    /// A trip with a quick way to look up where it stops.
    private struct IndexedTrip {
        let trip: Trip
        let stops: [String: Int]

        func secondsAway(_ index: Int) -> TimeInterval { trip.calls[index].secondsAway }
    }

    /// The moment one part of the trip has to fit in with, in seconds from now.
    private enum Limit {
        case time(TimeInterval)
        /// Another train. Staying on the same one needs no time to change.
        case train(id: String, time: TimeInterval)

        var seconds: TimeInterval {
            switch self {
            case .time(let seconds), .train(_, let seconds): seconds
            }
        }

        func margin(for trip: Trip) -> TimeInterval {
            switch self {
            case .time: 0
            case .train(let id, _): id == trip.id ? 0 : JourneySearch.changeTime
            }
        }
    }

    private let trips: [IndexedTrip]
    private let now: Date

    init(trips: [Trip], now: Date) {
        self.now = now
        self.trips = trips.map { trip in
            var stops: [String: Int] = [:]
            for (index, call) in trip.calls.enumerated() { stops[call.station] = index }
            return IndexedTrip(trip: trip, stops: stops)
        }
    }

    /// Up to four ways to visit the places in order. They differ in how the rider sets off.
    ///
    /// If a stop has set times, the way to the first such stop is worked out backwards, so the
    /// rider leaves as late as possible. After that the rider takes whatever arrives soonest.
    func journeys(from start: String, to destinations: [Destination]) -> Result {
        guard let first = destinations.first else { return Result() }
        let stations = [start] + destinations.map(\.station)
        var openings: [[[Ride]]] = []

        if let timed = destinations.dropLast().firstIndex(where: { $0.time.isWindow }),
           case .window(let from, _) = destinations[timed].time {
            openings = routes(through: stations, destinations, to: timed, by: from.timeIntervalSince(now))
        }
        if openings.isEmpty {
            openings = stretches(from: start, to: first.station).prefix(4).map { [$0] }
        }

        var result = Result()
        for opening in openings {
            switch complete(opening, through: destinations) {
            case .success(let journey):
                // Two ways with the same times on screen would look like a mistake.
                if !result.journeys.contains(where: { $0.looksLike(journey) }) {
                    result.journeys.append(journey)
                }
            case .failure(let failure):
                result.problem = result.problem ?? failure.problem
            }
        }
        if !result.journeys.isEmpty {
            result.problem = nil
        } else if result.problem == nil {
            result.problem = .noTrains(start: start, end: first.station)
        }
        return result
    }

    /// Ways to reach one of the destinations by a set time, leaving as late as possible.
    /// Each way has one stretch of rides per destination.
    private func routes(through stations: [String], _ destinations: [Destination], to index: Int,
                        by seconds: TimeInterval) -> [[[Ride]]] {
        guard seconds > 0 else { return [] }
        return stretches(from: stations[index], to: stations[index + 1], latest: .time(seconds)).prefix(4)
            .compactMap { last in
                var route = [last]
                for earlier in (0..<index).reversed() {
                    let next = route[0][0]
                    let leaves = next.board.secondsAway
                    let latest: Limit = if case .atLeast(let minutes) = destinations[earlier].time {
                        .time(leaves - Double(minutes) * 60)
                    } else {
                        .train(id: next.trip.id, time: leaves)
                    }
                    guard let stretch = stretches(from: stations[earlier], to: stations[earlier + 1],
                                                  latest: latest).first else { return nil }
                    route.insert(stretch, at: 0)
                }
                return route
            }
    }

    private struct Failure: Error {
        let problem: Problem
    }

    /// Carries on from the first stretches to the last destination, waiting at each stop as asked.
    private func complete(_ opening: [[Ride]], through destinations: [Destination]) -> Swift.Result<Journey, Failure> {
        var rides = opening.flatMap { $0 }
        var stopEnds: [Int] = []
        for stretch in opening { stopEnds.append((stopEnds.last ?? -1) + stretch.count) }
        var lateStops: [Journey.LateStop] = []

        // The stops the opening passes were planned already, except for the last of them.
        for index in (opening.count - 1)..<destinations.count {
            let place = destinations[index]
            let last = rides[rides.count - 1]
            let arrival = last.exit.secondsAway
            guard index < destinations.count - 1 else { break }

            let earliest: Limit
            switch place.time {
            case .passingThrough:
                earliest = .train(id: last.trip.id, time: arrival)
            case .atLeast(let minutes):
                earliest = .time(arrival + Double(minutes) * 60)
            case .window(let from, let until):
                let leave = until.timeIntervalSince(now)
                if arrival >= leave {
                    return .failure(Failure(problem: .tooLate(
                        station: place.station, arrival: now.addingTimeInterval(arrival), until: until)))
                }
                let late = arrival - from.timeIntervalSince(now)
                if late >= 60 {
                    lateStops.append(Journey.LateStop(station: place.station, seconds: late, from: from))
                }
                earliest = .time(max(arrival + Self.changeTime, leave))
            }

            let next = destinations[index + 1].station
            guard let stretch = stretches(from: place.station, to: next, earliest: earliest).first else {
                return .failure(Failure(problem: .noTrains(start: place.station, end: next)))
            }
            rides += stretch
            stopEnds.append(rides.count - 1)
        }
        return .success(Journey(rides: rides, stopEnds: stopEnds, lateStops: lateStops))
    }

    /// Ways to get between two stations. They come soonest arrival first or, with a `latest`
    /// arrival, latest departure first.
    private func stretches(from start: String, to end: String, earliest: Limit? = nil,
                           latest: Limit? = nil) -> [[Ride]] {
        guard let latest else { return search(from: start, to: end, earliest: earliest) }
        let floor = latest.seconds - Self.earliestStart
        let found = search(from: start, to: end, latest: latest, floor: floor)
        return found.isEmpty && floor > 0 ? search(from: start, to: end, latest: latest) : found
    }

    private func search(from start: String, to end: String, earliest: Limit? = nil,
                        latest: Limit? = nil, floor: TimeInterval = 0) -> [[Ride]] {
        guard start != end else { return [] }
        var found: [[Ride]] = []
        // Only the soonest arrival matters after the first stretch, so anything later is skipped.
        var soonest = TimeInterval.infinity
        func isTooLate(_ seconds: TimeInterval) -> Bool { earliest != nil && seconds > soonest }
        func isInTime(_ trip: IndexedTrip, at index: Int) -> Bool {
            guard let latest else { return true }
            return trip.secondsAway(index) <= latest.seconds - latest.margin(for: trip.trip)
        }

        // Trains that reach the destination in time, so the search below has fewer to go through.
        let arriving = trips.compactMap { trip -> (train: IndexedTrip, last: Int)? in
            guard let last = trip.stops[end], last > 0, isInTime(trip, at: last) else { return nil }
            return (trip, last)
        }

        for first in trips {
            guard let board = first.stops[start], !first.trip.calls[board].hasDeparted else { continue }
            let leaves = first.secondsAway(board)
            if let earliest, leaves < earliest.seconds + earliest.margin(for: first.trip) { continue }
            if let latest, leaves < floor || leaves > latest.seconds { continue }
            if isTooLate(leaves) { continue }

            if let exit = first.stops[end], exit > board {
                guard isInTime(first, at: exit) else { continue }
                soonest = min(soonest, first.secondsAway(exit))
                found.append([Ride(trip: first.trip, boardIndex: board, exitIndex: exit)])
                continue
            }
            for (second, last) in arriving where second.secondsAway(last) > leaves {
                guard !isTooLate(second.secondsAway(last)), second.trip.id != first.trip.id else { continue }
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

        // Then fewest changes, then the shortest time on the way.
        let isBackwards = latest != nil
        found.sort { a, b in
            let (startA, startB) = (a[0].board.secondsAway, b[0].board.secondsAway)
            let (endA, endB) = (a[a.count - 1].exit.secondsAway, b[b.count - 1].exit.secondsAway)
            if isBackwards, startA != startB { return startA > startB }
            if !isBackwards, endA != endB { return endA < endB }
            if a.count != b.count { return a.count < b.count }
            return isBackwards ? endA < endB : startA > startB
        }
        // Several ways of catching the same last (or first) train are really one option.
        var trains = Set<String>()
        return found.filter { trains.insert($0[isBackwards ? 0 : $0.count - 1].trip.id).inserted }
    }
}
