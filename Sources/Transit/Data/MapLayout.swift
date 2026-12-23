import Foundation

/// Where a station's name sits next to its dot.
enum LabelSide: String, Sendable {
    case leading, trailing, above, below
    /// Below and to the left, to stay clear of a horizontal line.
    case belowLeading
    /// Tilted names, for stations close together on a horizontal stretch.
    case tiltedUp, tiltedDownLeading, tiltedDownTrailing
    /// Running up the page beside a vertical line.
    case upright
}

/// A station's place on the diagram.
struct MapStop: Equatable, Sendable {
    let station: String
    let point: CGPoint
    /// Distance along the track, used to move trains between stops.
    let distance: CGFloat
}

/// One continuous coloured stroke on the diagram.
struct Track: Identifiable, Sendable {
    let id: Int
    let line: LineID
    /// The corners of the stroke, including both ends.
    let corners: [CGPoint]
    let stops: [MapStop]
}

/// The diagram itself. Coordinates are in map units on a canvas about 400 wide and 510 tall,
/// and `MapCamera` scales them to the screen.
enum MapLayout {
    /// The part of the canvas that has to stay visible when zoomed right out.
    static let bounds = CGRect(x: 4, y: 22, width: 394, height: 486)

    /// Stations named even when the whole network is on screen.
    static let majorStations: Set<String> = [
        "Cape Town", "Century City", "Bellville", "Athlone", "Retreat", "Fish Hoek",
        "Simon's Town", "Philippi", "Kapteinsklip", "Chris Hani", "Eerste River", "Strand",
        "Stellenbosch", "Wellington", "Worcester", "Malmesbury",
    ]

    /// Ends of lines, drawn with a ring.
    static let termini: Set<String> = [
        "Simon's Town", "Retreat", "Chris Hani", "Kapteinsklip", "Strand", "Wellington",
        "Worcester", "Malmesbury",
    ]

    // MARK: Drawing instructions

    private enum Mark {
        /// A station at an exact place.
        case stop(String, CGFloat, CGFloat, LabelSide)
        /// A corner with no station.
        case bend(CGFloat, CGFloat)
        /// Stations spaced evenly between the exact ones on either side.
        case spread([String], LabelSide)
    }

    private static let plan: [(LineID, [Mark])] = [
        // Outer branches sit underneath the lines they join.
        (.outer, [
            .stop("Kraaifontein", 310, 212, .trailing),
            .bend(310, 182),
            .spread(["Fisantekraal", "Mellish", "Mikpunt", "Klipheuwel", "Wintervogel",
                     "Kalbaskraal", "Abbotsdale"], .leading),
            .stop("Malmesbury", 250, 122, .leading),
        ]),
        (.outer, [
            .stop("Wellington", 350, 116, .leading),
            .bend(350, 96),
            .spread(["Malan", "Soetendal", "Hermon", "Voëlvlei", "Gouda", "Tulbaghweg", "Artois",
                     "Wolseley", "Romans River", "Bree River", "Botha", "Goudini Road",
                     "Chavonnes"], .trailing),
            .stop("Worcester", 290, 36, .leading),
        ]),
        (.northern, [
            .stop("Cape Town", 40, 226, .above),
            .stop("Woodstock", 56, 226, .tiltedDownLeading),
            .stop("Salt River", 70, 226, .tiltedDownLeading),
            .stop("Koeberg Road", 84, 226, .tiltedDownTrailing),
            .stop("Maitland", 98, 226, .tiltedDownTrailing),
            .stop("Woltemade", 116, 226, .tiltedUp),
            .stop("Mutual", 134, 226, .tiltedUp),
            .spread(["Thornton", "Goodwood", "Vasco", "Elsies River", "Parow", "Tygerberg"],
                    .tiltedUp),
            .stop("Bellville", 262, 226, .belowLeading),
            .spread(["Stikland", "Brackenfell"], .tiltedUp),
            .bend(296, 226),
            .stop("Eikenfontein", 301, 221, .trailing),
            .stop("Kraaifontein", 310, 212, .trailing),
            .bend(350, 172),
            .stop("Muldersvlei", 350, 166, .trailing),
            .spread(["Klapmuts", "Paarl", "Huguenot", "Dal Josafat", "M'bekweni"], .trailing),
            .stop("Wellington", 350, 116, .leading),
        ]),
        (.northern, [
            .stop("Cape Town", 40, 214, .above),
            .stop("Esplanade", 54, 214, .tiltedUp),
            .bend(66, 214),
            .stop("Ysterplaat", 82, 198, .tiltedUp),
            .bend(102, 178),
            .stop("Kentemade", 112, 178, .tiltedUp),
            .spread(["Century City", "Akasiapark", "Monte Vista", "De Grendel", "Avondale"],
                    .tiltedUp),
            .stop("Oosterzee", 208, 178, .tiltedUp),
            .bend(214, 178),
            .stop("Bellville", 262, 226, .belowLeading),
        ]),
        (.northern, [
            .stop("Bellville", 262, 226, .belowLeading),
            .spread(["Kuils River", "Blackheath"], .trailing),
            .stop("Melton Rose", 304, 268, .leading),
            .stop("Eerste River", 318, 282, .trailing),
            .spread(["Faure"], .trailing),
            .bend(350, 314),
            .stop("Firgrove", 350, 318, .trailing),
            .spread(["Somerset West", "Van Der Stel"], .trailing),
            .stop("Strand", 350, 372, .below),
        ]),
        (.northern, [
            .stop("Eerste River", 318, 282, .trailing),
            .bend(350, 250),
            .spread(["Lynedoch", "Vlottenburg", "Stellenbosch", "Du Toit", "Koelenhof"],
                    .trailing),
            .stop("Muldersvlei", 350, 166, .trailing),
        ]),
        (.central, [
            .stop("Cape Town", 40, 220, .above),
            .stop("Esplanade", 54, 220, .tiltedUp),
            .bend(68, 220),
            .stop("Ysterplaat", 86, 202, .tiltedUp),
            .bend(92, 196),
            .bend(104, 196),
            .stop("Mutual", 134, 226, .tiltedUp),
            .bend(180, 272),
            .bend(180, 302),
            .stop("Langa", 190, 312, .trailing),
        ]),
        (.central, [
            .stop("Cape Town", 40, 232, .above),
            .stop("Woodstock", 56, 232, .tiltedDownLeading),
            .stop("Salt River", 70, 232, .tiltedDownLeading),
            .stop("Koeberg Road", 84, 232, .tiltedDownTrailing),
            .stop("Maitland", 98, 232, .tiltedDownTrailing),
            .bend(110, 232),
            .stop("Ndabeni", 118, 240, .trailing),
            .stop("Pinelands", 130, 252, .trailing),
            .stop("Langa", 190, 312, .trailing),
            .stop("Bonteheuwel", 202, 324, .leading),
            .spread(["Netreg", "Heideveld", "Nyanga"], .trailing),
            .stop("Philippi", 250, 372, .trailing),
            .spread(["Stock Road", "Mandalay", "Nolungile", "Nonkqubela", "Khayelitsha",
                     "Kuyasa"], .trailing),
            .stop("Chris Hani", 330, 452, .below),
        ]),
        (.central, [
            .stop("Philippi", 250, 372, .trailing),
            .spread(["Lentegeur", "Mitchell's Plain"], .leading),
            .bend(212, 410),
            .stop("Kapteinsklip", 212, 454, .below),
        ]),
        (.central, [
            .stop("Bonteheuwel", 202, 324, .leading),
            .spread(["Lavistown", "Belhar", "Unibell"], .trailing),
            .stop("Pentech", 257, 269, .leading),
            .bend(262, 264),
            .spread(["Sarepta"], .trailing),
            .stop("Bellville", 262, 232, .belowLeading),
        ]),
        (.capeFlats, [
            .stop("Cape Town", 40, 238, .above),
            .stop("Woodstock", 56, 238, .tiltedDownLeading),
            .stop("Salt River", 70, 238, .tiltedDownLeading),
            .stop("Koeberg Road", 84, 238, .tiltedDownTrailing),
            .stop("Maitland", 98, 238, .tiltedDownTrailing),
            .bend(107, 238),
            .stop("Ndabeni", 115, 246, .leading),
            .stop("Pinelands", 126, 257, .leading),
            .spread(["Hazendal", "Athlone", "Crawford", "Lansdowne"], .leading),
            .bend(168, 299),
            .stop("Wetton", 168, 313, .leading),
            .bend(168, 330),
            .spread(["Ottery", "Southfield"], .trailing),
            .bend(86, 412),
            .stop("Heathfield", 86, 419, .leading),
            .stop("Retreat", 86, 430, .leading),
        ]),
        (.southern, [
            .stop("Cape Town", 40, 244, .above),
            .stop("Woodstock", 56, 244, .tiltedDownLeading),
            .stop("Salt River", 70, 244, .tiltedDownLeading),
            .bend(80, 244),
            .stop("Observatory", 80, 274, .leading),
            .spread(["Mowbray", "Rosebank", "Rondebosch", "Newlands", "Claremont",
                     "Harfield Road", "Kenilworth", "Wynberg", "Wittebome", "Plumstead",
                     "Steurhof", "Diep River"], .leading),
            .stop("Heathfield", 80, 419, .leading),
            .stop("Retreat", 80, 430, .leading),
            .spread(["Steenberg", "Lakeside", "False Bay", "Muizenberg", "St. James",
                     "Kalk Bay", "Fish Hoek", "Sunny Cove", "Glencairn"], .leading),
            .stop("Simon's Town", 144, 494, .trailing),
        ]),
    ]

    // MARK: Results

    static let tracks: [Track] = plan.enumerated().map { index, entry in
        makeTrack(id: index, line: entry.0, marks: entry.1)
    }

    static let labelSides: [String: LabelSide] = {
        var sides: [String: LabelSide] = [:]
        for (_, marks) in plan {
            for mark in marks {
                switch mark {
                case .stop(let name, _, _, let side):
                    sides[name] = sides[name] ?? side
                case .spread(let names, let side):
                    for name in names { sides[name] = sides[name] ?? side }
                case .bend:
                    break
                }
            }
        }
        return sides
    }()

    /// Every place a station is drawn. Shared stations appear once per coloured stroke.
    static let points: [String: [CGPoint]] = {
        var result: [String: [CGPoint]] = [:]
        for track in tracks {
            for stop in track.stops where !(result[stop.station] ?? []).contains(stop.point) {
                result[stop.station, default: []].append(stop.point)
            }
        }
        return result
    }()

    /// The middle of all the places a station is drawn.
    static func center(of station: String) -> CGPoint? {
        guard let all = points[station], let first = all.first else { return nil }
        let xs = all.map(\.x), ys = all.map(\.y)
        return CGPoint(x: ((xs.min() ?? first.x) + (xs.max() ?? first.x)) / 2,
                       y: ((ys.min() ?? first.y) + (ys.max() ?? first.y)) / 2)
    }

    /// Where a train is on the diagram, and the angle it is facing in degrees (0 is right).
    static func place(of trip: Trip) -> (point: CGPoint, angle: Double)? {
        guard let next = trip.nextCall else { return nil }
        guard let previous = trip.previousCall else {
            guard let start = center(of: next.station) else { return nil }
            return (start, trip.direction == .fromCapeTown ? 0 : 180)
        }
        return place(from: previous.station, to: next.station, progress: trip.progress,
                     line: trip.line)
    }

    static func place(from: String, to: String, progress: Double, line: LineID)
        -> (point: CGPoint, angle: Double)? {
        guard let leg = leg(from: from, to: to, line: line) else { return nil }
        let travelled = leg.start + (leg.end - leg.start) * CGFloat(min(max(progress, 0), 1))
        let corners = leg.track.corners
        let sign: CGFloat = leg.end >= leg.start ? 1 : -1
        // Looking slightly behind and ahead turns the arrow smoothly through corners.
        let behind = point(on: corners, at: travelled - 3 * sign)
        let ahead = point(on: corners, at: travelled + 3 * sign)
        let angle = atan2(Double(ahead.y - behind.y), Double(ahead.x - behind.x)) * 180 / .pi
        return (point(on: corners, at: travelled), angle)
    }

    /// The piece of track between two neighbouring stations. A line's own track comes first,
    /// then any other, because outer trains share the Northern Line out of the city.
    static func leg(from: String, to: String, line: LineID)
        -> (track: Track, start: CGFloat, end: CGFloat)? {
        for track in tracks.filter({ $0.line == line }) + tracks.filter({ $0.line != line }) {
            guard let a = track.stops.firstIndex(where: { $0.station == from }),
                  let b = track.stops.firstIndex(where: { $0.station == to }),
                  abs(a - b) == 1 else { continue }
            return (track, track.stops[a].distance, track.stops[b].distance)
        }
        return nil
    }

    // MARK: Geometry

    private static func makeTrack(id: Int, line: LineID, marks: [Mark]) -> Track {
        // First pass: the corners, and how far along each exact point is.
        var corners: [CGPoint] = []
        var distance: CGFloat = 0
        var exact: [Int: CGFloat] = [:]
        for (index, mark) in marks.enumerated() {
            let next: CGPoint
            switch mark {
            case .stop(_, let x, let y, _), .bend(let x, let y): next = CGPoint(x: x, y: y)
            case .spread: continue
            }
            if let last = corners.last { distance += hypot(next.x - last.x, next.y - last.y) }
            corners.append(next)
            exact[index] = distance
        }

        // Second pass: the stops, spacing out the ones without an exact place.
        var stops: [MapStop] = []
        for (index, mark) in marks.enumerated() {
            switch mark {
            case .bend:
                break
            case .stop(let name, let x, let y, _):
                stops.append(MapStop(station: name, point: CGPoint(x: x, y: y),
                                     distance: exact[index] ?? 0))
            case .spread(let names, _):
                let before = stops.last?.distance ?? 0
                let after = marks.indices.first { i in
                    if i > index, case .stop = marks[i] { return true }
                    return false
                }.flatMap { exact[$0] } ?? distance
                let gap = (after - before) / CGFloat(names.count + 1)
                for (offset, name) in names.enumerated() {
                    let at = before + gap * CGFloat(offset + 1)
                    stops.append(MapStop(station: name, point: point(on: corners, at: at),
                                         distance: at))
                }
            }
        }
        return Track(id: id, line: line, corners: corners, stops: stops)
    }

    private static func point(on corners: [CGPoint], at distance: CGFloat) -> CGPoint {
        var left = max(distance, 0)
        for (a, b) in zip(corners, corners.dropFirst()) {
            let length = hypot(b.x - a.x, b.y - a.y)
            if left <= length, length > 0 {
                let t = left / length
                return CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            }
            left -= length
        }
        return corners[corners.count - 1]
    }
}
