import Foundation

/// The Western Cape network: five lines and the twelve services that run on them.
/// Station names and order follow the rail operations map.
enum RailNetwork {
    static let lines: [RailLine] = [
        RailLine(id: .southern, name: "Southern Line", shortName: "Southern",
                 summary: "Cape Town to Simon's Town"),
        RailLine(id: .capeFlats, name: "Cape Flats Line", shortName: "Cape Flats",
                 summary: "Cape Town to Retreat"),
        RailLine(id: .central, name: "Central Line", shortName: "Central",
                 summary: "Chris Hani, Kapteinsklip and Bellville"),
        RailLine(id: .northern, name: "Northern Line", shortName: "Northern",
                 summary: "Strand, Stellenbosch and Wellington"),
        RailLine(id: .outer, name: "Malmesbury and Worcester", shortName: "Worcester",
                 summary: "Outer northern branches"),
    ]

    static func line(_ id: LineID) -> RailLine {
        lines.first { $0.id == id }!
    }

    // MARK: Shared stretches of track

    private static let cityToMaitland = [
        "Cape Town", "Woodstock", "Salt River", "Koeberg Road", "Maitland",
    ]
    private static let cityToBellville = cityToMaitland + [
        "Woltemade", "Mutual", "Thornton", "Goodwood", "Vasco", "Elsies River", "Parow",
        "Tygerberg", "Bellville",
    ]
    private static let cityToKraaifontein = cityToBellville + [
        "Stikland", "Brackenfell", "Eikenfontein", "Kraaifontein",
    ]
    private static let cityToWellington = cityToKraaifontein + [
        "Muldersvlei", "Klapmuts", "Paarl", "Huguenot", "Dal Josafat", "M'bekweni", "Wellington",
    ]
    private static let cityToEersteRiver = cityToBellville + [
        "Kuils River", "Blackheath", "Melton Rose", "Eerste River",
    ]
    private static let cityToBonteheuwelViaPinelands = cityToMaitland + [
        "Ndabeni", "Pinelands", "Langa", "Bonteheuwel",
    ]
    private static let cityToBonteheuwelViaMutual = [
        "Cape Town", "Esplanade", "Ysterplaat", "Mutual", "Langa", "Bonteheuwel",
    ]
    private static let bonteheuwelToPhilippi = ["Netreg", "Heideveld", "Nyanga", "Philippi"]

    // MARK: Services

    static let routes: [Route] = [
        Route(id: "simons-town", line: .southern, stations: [
            "Cape Town", "Woodstock", "Salt River", "Observatory", "Mowbray", "Rosebank",
            "Rondebosch", "Newlands", "Claremont", "Harfield Road", "Kenilworth", "Wynberg",
            "Wittebome", "Plumstead", "Steurhof", "Diep River", "Heathfield", "Retreat",
            "Steenberg", "Lakeside", "False Bay", "Muizenberg", "St. James", "Kalk Bay",
            "Fish Hoek", "Sunny Cove", "Glencairn", "Simon's Town",
        ]),
        Route(id: "retreat", line: .capeFlats, stations: cityToMaitland + [
            "Ndabeni", "Pinelands", "Hazendal", "Athlone", "Crawford", "Lansdowne", "Wetton",
            "Ottery", "Southfield", "Heathfield", "Retreat",
        ]),
        Route(id: "chris-hani", line: .central,
              stations: cityToBonteheuwelViaMutual + bonteheuwelToPhilippi + [
                  "Stock Road", "Mandalay", "Nolungile", "Nonkqubela", "Khayelitsha", "Kuyasa",
                  "Chris Hani",
              ]),
        Route(id: "kapteinsklip", line: .central,
              stations: cityToBonteheuwelViaPinelands + bonteheuwelToPhilippi + [
                  "Lentegeur", "Mitchell's Plain", "Kapteinsklip",
              ]),
        // The operations document says "via Sarepta" but not which way the train leaves the
        // city. This assumes via Pinelands.
        Route(id: "bellville-sarepta", line: .central, stations: cityToBonteheuwelViaPinelands + [
            "Lavistown", "Belhar", "Unibell", "Pentech", "Sarepta", "Bellville",
        ]),
        Route(id: "bellville-monte-vista", line: .northern, stations: [
            "Cape Town", "Esplanade", "Ysterplaat", "Kentemade", "Century City", "Akasiapark",
            "Monte Vista", "De Grendel", "Avondale", "Oosterzee", "Bellville",
        ]),
        Route(id: "kraaifontein", line: .northern, stations: cityToKraaifontein),
        Route(id: "wellington", line: .northern, stations: cityToWellington),
        Route(id: "strand", line: .northern, stations: cityToEersteRiver + [
            "Faure", "Firgrove", "Somerset West", "Van Der Stel", "Strand",
        ]),
        Route(id: "muldersvlei", line: .northern, stations: cityToEersteRiver + [
            "Lynedoch", "Vlottenburg", "Stellenbosch", "Du Toit", "Koelenhof", "Muldersvlei",
        ]),
        Route(id: "malmesbury", line: .outer, stations: cityToKraaifontein + [
            "Fisantekraal", "Mellish", "Mikpunt", "Klipheuwel", "Wintervogel", "Kalbaskraal",
            "Abbotsdale", "Malmesbury",
        ]),
        Route(id: "worcester", line: .outer, stations: cityToWellington + [
            "Malan", "Soetendal", "Hermon", "Voëlvlei", "Gouda", "Tulbaghweg", "Artois",
            "Wolseley", "Romans River", "Bree River", "Botha", "Goudini Road", "Chavonnes",
            "Worcester",
        ]),
    ]

    static func routes(on line: LineID) -> [Route] {
        routes.filter { $0.line == line }
    }

    static func route(_ id: String) -> Route {
        routes.first { $0.id == id }!
    }

    /// Whether one train can take a rider between two stations, whichever way it is going.
    static func hasDirectRoute(between a: String, and b: String) -> Bool {
        routes.contains { $0.stations.contains(a) && $0.stations.contains(b) }
    }

    /// Every station once, in alphabetical order.
    static let stations: [String] = Set(routes.flatMap(\.stations)).sorted()

    /// The lines that stop at a station, in map order.
    static func lines(serving station: String) -> [LineID] {
        servingLines[station] ?? []
    }

    private static let servingLines: [String: [LineID]] = {
        var result: [String: [LineID]] = [:]
        for line in LineID.allCases {
            for station in Set(routes(on: line).flatMap(\.stations)) {
                result[station, default: []].append(line)
            }
        }
        return result
    }()
}
