import Foundation

/// The five coloured lines on the map.
enum LineID: String, CaseIterable, Identifiable, Hashable, Sendable {
    case southern
    case capeFlats
    case central
    case northern
    case outer

    var id: String { rawValue }
}

struct RailLine: Identifiable, Hashable, Sendable {
    let id: LineID
    let name: String
    let shortName: String
    let summary: String
}

/// Every service starts or ends at Cape Town, so there are only two directions.
enum Direction: String, CaseIterable, Identifiable, Hashable, Sendable {
    case toCapeTown
    case fromCapeTown

    var id: String { rawValue }

    var label: String {
        switch self {
        case .toCapeTown: "To Cape Town"
        case .fromCapeTown: "From Cape Town"
        }
    }

    var reversed: Direction {
        self == .toCapeTown ? .fromCapeTown : .toCapeTown
    }
}

/// One service, such as Cape Town to Simon's Town.
struct Route: Identifiable, Hashable, Sendable {
    let id: String
    let line: LineID
    /// Every stop in order, always starting at Cape Town.
    let stations: [String]

    var outerEnd: String { stations[stations.count - 1] }

    /// The name on the branch buttons. Two routes end at Bellville, so one goes by its way there.
    var branchName: String { id == "bellville-monte-vista" ? "Monte Vista" : outerEnd }

    /// The stops in the order a train going that way reaches them.
    func stations(heading direction: Direction) -> [String] {
        direction == .fromCapeTown ? stations : stations.reversed()
    }

    func destination(heading direction: Direction) -> String {
        direction == .fromCapeTown ? outerEnd : stations[0]
    }
}
