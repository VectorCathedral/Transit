import Foundation

/// The trips at one moment.
struct FeedUpdate: Sendable {
    /// The time all the countdowns start from. The sample's clock can run faster than a real one.
    let time: Date
    let trips: [Trip]
}

/// Where the app gets its trips from.
///
/// The screens only ever talk to this protocol. Today `SampleFeed` answers with simulated
/// trains. When the server exists, write a `ServerFeed` that downloads the same information
/// and hand it to `AppModel` instead. No screen has to change.
protocol TrainFeed: Sendable {
    /// Trips running now, plus the ones on the timetable for at least the next `seconds`.
    /// Longer plans need to look further ahead.
    func update(ahead seconds: TimeInterval) async throws -> FeedUpdate
    /// How long to wait between requests.
    var refreshInterval: Duration { get }
}
