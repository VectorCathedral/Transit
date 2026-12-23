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

    /// A time of day, such as "15:30".
    static func clock(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minute = parts.minute ?? 0
        let hour = parts.hour ?? 0
        return (hour < 10 ? "0" : "") + "\(hour):" + (minute < 10 ? "0" : "") + "\(minute)"
    }

    /// The same, with the day of the week if it isn't today: "15:30 on Thursday".
    static func clock(_ date: Date, today: Date) -> String {
        if Calendar.current.isDate(date, inSameDayAs: today) { return clock(date) }
        return "\(clock(date)) on \(date.formatted(.dateTime.weekday(.wide)))"
    }

    /// "15:30 to 16:20" or "30 min". Nil when just passing through.
    static func stopTime(_ time: StopTime) -> String? {
        switch time {
        case .passingThrough: nil
        case .atLeast(let minutes): eta(Double(minutes) * 60)
        case .window(let from, let until): "\(clock(from)) to \(clock(until))"
        }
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
