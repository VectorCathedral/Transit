import Foundation

/// How much time the rider wants at a stop on the way.
enum StopTime: Hashable, Sendable {
    /// Carry on with the next train.
    case passingThrough
    /// Stay at least this many minutes.
    case atLeast(minutes: Int)
    /// Be there by the first time, and leave after the second.
    case window(from: Date, until: Date)

    static let lengths = [15, 30, 60, 120, 180]

    var isWindow: Bool {
        if case .window = self { return true }
        return false
    }

    /// A window made from two times of day. It is today, or tomorrow if today's has already ended.
    /// Nil if the second time isn't later than the first.
    static func window(from: Date, until: Date, after now: Date,
                       calendar: Calendar = .current) -> StopTime? {
        func moment(_ time: Date, on day: Date) -> Date? {
            let parts = calendar.dateComponents([.hour, .minute], from: time)
            return calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: day)
        }
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
              let endsToday = moment(until, on: now) else { return nil }
        let day = endsToday > now ? now : tomorrow
        guard let start = moment(from, on: day), let end = moment(until, on: day), start < end else { return nil }
        return .window(from: start, until: end)
    }
}

/// A place the rider is going.
struct Destination: Hashable, Sendable {
    var station: String
    /// Only counts for stops on the way, not for the last one.
    var time = StopTime.passingThrough
}
