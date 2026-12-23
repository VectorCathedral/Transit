import Foundation

/// Turns numbers into the short phrases riders see.
enum Wording {
    static func minutes(_ seconds: TimeInterval) -> Int {
        Swift.max(0, Int((seconds / 60).rounded()))
    }

    /// "Now", "6 min" or "1 h 5 min".
    static func eta(_ seconds: TimeInterval) -> String {
        let total = minutes(seconds)
        if total == 0 { return "Now" }
        if total < 60 { return "\(total) min" }
        let rest = total % 60
        return rest == 0 ? "\(total / 60) h" : "\(total / 60) h \(rest) min"
    }

    static func lastReport(_ trip: Trip) -> String {
        guard trip.isRunning else { return "On the timetable, not running yet" }
        switch trip.signal {
        case .quiet(let minutes):
            return "No signal for \(minutes) min, times are estimates"
        case .live:
            let seconds = Int(trip.reportAge)
            return seconds < 3 ? "Updated just now" : "Updated \(seconds) seconds ago"
        }
    }

    static func punctuality(_ trip: Trip) -> String {
        trip.minutesLate == 0 ? "On time" : "\(trip.minutesLate) min late"
    }

    static func changes(_ count: Int) -> String {
        switch count {
        case 0: "no changes"
        case 1: "1 change"
        default: "\(count) changes"
        }
    }

    static func trains(_ count: Int) -> String {
        switch count {
        case 0: "No trains"
        case 1: "1 train"
        default: "\(count) trains"
        }
    }
}
