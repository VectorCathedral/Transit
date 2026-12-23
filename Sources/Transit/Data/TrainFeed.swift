import Foundation

/// Where the app gets its trips from.
///
/// The screens only ever talk to this protocol. Today `SampleFeed` answers with simulated
/// trains. When the server exists, write a `ServerFeed` that downloads the same information
/// and hand it to `AppModel` instead. No screen has to change.
protocol TrainFeed: Sendable {
    /// Trips running now, plus the ones on the timetable for at least the next `seconds`.
    /// Longer plans need to look further ahead.
    func trips(ahead seconds: TimeInterval) async throws -> [Trip]
    /// How long to wait between requests.
    var refreshInterval: Duration { get }
}
