import Foundation

/// Part of a trip: where the rider gets on one train and where they get off it.
struct Journey: Identifiable, Hashable, Sendable {
    let trip: Trip
    /// Positions of the two stations in `trip.calls`.
    let boardIndex: Int
    let exitIndex: Int
    /// True once the feed has stopped sending this trip because the train reached its last stop.
    var trainHasFinished = false

    /// Nil if the train doesn't stop at both stations, or reaches them in the other order.
    init?(on trip: Trip, from start: String, to end: String) {
        guard let board = trip.calls.firstIndex(where: { $0.station == start }),
              let exit = trip.calls.firstIndex(where: { $0.station == end }),
              board < exit else { return nil }
        self.trip = trip
        boardIndex = board
        exitIndex = exit
    }

    var id: String { "\(trip.id) \(board.station) \(exit.station)" }

    var board: Call { trip.calls[boardIndex] }
    var exit: Call { trip.calls[exitIndex] }

    /// Every stop from getting on to getting off.
    var calls: ArraySlice<Call> { trip.calls[boardIndex...exitIndex] }

    /// Time spent on the train.
    var duration: TimeInterval { exit.secondsAway - board.secondsAway }

    var hasArrived: Bool { trainHasFinished || exit.hasDeparted || exit.secondsAway <= 0 }

    /// The same journey with the latest times.
    func updated(from trips: [Trip]) -> Journey {
        guard let latest = trips.first(where: { $0.id == trip.id }),
              let journey = Journey(on: latest, from: board.station, to: exit.station) else {
            var finished = self
            finished.trainHasFinished = true
            return finished
        }
        return journey
    }
}

extension Array where Element == Trip {
    /// Trains that go from one station to another without a change and can still be caught,
    /// earliest arrival first.
    func directJourneys(from start: String, to end: String) -> [Journey] {
        compactMap { Journey(on: $0, from: start, to: end) }
            .filter { !$0.board.hasDeparted }
            .sorted { $0.exit.secondsAway < $1.exit.secondsAway }
    }
}
