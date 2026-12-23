import SwiftUI

/// Draws the coloured lines, stations and names. Trains are separate views on top.
struct NetworkCanvas: View, Animatable {
    var camera: MapCamera
    let viewport: CGRect
    let filter: LineID?
    let homeStation: String

    @Environment(\.colorScheme) private var colorScheme

    /// Lets the camera glide instead of jumping when it changes inside `withAnimation`.
    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(camera.zoom, AnimatablePair(camera.pan.width, camera.pan.height)) }
        set {
            camera.zoom = newValue.first
            camera.pan = CGSize(width: newValue.second.first, height: newValue.second.second)
        }
    }

    private var frame: MapFrame { MapFrame(viewport: viewport, camera: camera) }

    /// Lines and dots grow as you zoom in, but more slowly than the map does.
    private var weight: CGFloat { min(2.4, max(0.8, frame.scale.squareRoot())) }

    /// Stations where several coloured lines share a platform.
    private static let interchanges = [
        "Woodstock", "Salt River", "Koeberg Road", "Maitland", "Esplanade", "Ysterplaat",
        "Ndabeni", "Pinelands", "Heathfield",
    ]

    var body: some View {
        Canvas { context, _ in
            drawTracks(in: context)
            drawStations(in: context)
            drawNames(in: context)
        }
        .id(colorScheme)
        .accessibilityHidden(true)
    }

    // MARK: Lines

    private func drawTracks(in context: GraphicsContext) {
        for track in MapLayout.tracks {
            var layer = context
            layer.opacity = opacity(of: track.line)
            layer.stroke(
                path(along: track), with: .color(track.line.color),
                style: StrokeStyle(lineWidth: 5 * weight, lineCap: .round, lineJoin: .round)
            )
        }
        for track in MapLayout.tracks {
            var layer = context
            layer.opacity = opacity(of: track.line)
            var dots = Path()
            for stop in track.stops {
                dots.addEllipse(in: circle(around: frame.onScreen(stop.point), radius: 1.7 * weight))
            }
            layer.fill(dots, with: .color(.white))
        }
    }

    private func path(along track: Track) -> Path {
        let corners = track.corners.map(frame.onScreen)
        var path = Path()
        path.move(to: corners[0])
        for index in 1..<(corners.count - 1) {
            path.addArc(tangent1End: corners[index], tangent2End: corners[index + 1],
                        radius: 10 * frame.scale)
        }
        path.addLine(to: corners[corners.count - 1])
        return path
    }

    private func opacity(of line: LineID) -> Double {
        filter == nil || filter == line ? 1 : 0.14
    }

    // MARK: Stations

    private func drawStations(in context: GraphicsContext) {
        for station in MapLayout.termini {
            drawRing(at: station, radius: 4.5, width: 2, in: context)
        }
        drawRing(at: "Bellville", radius: 5, width: 2, in: context)

        if frame.showsEveryStation {
            for station in Self.interchanges {
                drawRing(at: station, radius: 3, width: 1.4, in: context)
            }
        }

        // The city terminus is a solid bar across every line.
        var bar = Path()
        bar.move(to: frame.onScreen(CGPoint(x: 40, y: 212)))
        bar.addLine(to: frame.onScreen(CGPoint(x: 40, y: 246)))
        context.stroke(bar, with: .color(Theme.ink),
                       style: StrokeStyle(lineWidth: 11 * weight, lineCap: .round))

        if homeStation != "Cape Town" {
            drawRing(at: homeStation, radius: 6, width: 3, in: context)
        }
    }

    /// A ring around a station, stretched to cover every line that stops there.
    private func drawRing(at station: String, radius: CGFloat, width: CGFloat, in context: GraphicsContext) {
        let points = (MapLayout.points[station] ?? []).map(frame.onScreen)
            .sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        guard let first = points.first, let last = points.last else { return }

        var layer = context
        layer.opacity = isShown(station) ? 1 : 0.2
        var line = Path()
        line.move(to: first)
        // A line of no length at all wouldn't be drawn, so nudge the end slightly.
        line.addLine(to: CGPoint(x: last.x + 0.01, y: last.y))
        layer.stroke(line, with: .color(Theme.ink),
                     style: StrokeStyle(lineWidth: (2 * radius + width) * weight, lineCap: .round))
        layer.stroke(line, with: .color(Theme.card),
                     style: StrokeStyle(lineWidth: (2 * radius - width) * weight, lineCap: .round))
    }

    private func isShown(_ station: String) -> Bool {
        guard let filter else { return true }
        return RailNetwork.lines(serving: station).contains(filter)
    }

    private func circle(around center: CGPoint, radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    // MARK: Names

    private func drawNames(in context: GraphicsContext) {
        let showsAll = frame.showsEveryStation
        let size = max(9, min(12.5, 10.5 * max(0.86, min(1.15, frame.scale))))

        for station in RailNetwork.stations {
            let isHome = station == homeStation
            let isMajor = MapLayout.majorStations.contains(station)
            guard isHome || isMajor || showsAll else { continue }
            guard isHome || station == "Cape Town" || isShown(station) else { continue }

            if station == "Cape Town" {
                drawCapeTown(size: size * 1.14, in: context)
                continue
            }
            guard let center = MapLayout.center(of: station) else { continue }

            var side = MapLayout.labelSides[station] ?? .trailing
            if !showsAll {
                // With fewer names on the map there is room for a tidier position.
                if station == "Stellenbosch" { side = .upright }
                if station == "Century City" { side = .above }
            }
            let gap = halfWidth(of: station, side: side) + (isHome ? 11 : isMajor ? 8.5 : 6.5) * weight
            drawName(station, at: frame.onScreen(center), side: side,
                     size: isHome ? size * 1.14 : size, isBold: isHome, gap: gap, in: context)
        }
    }

    private func drawCapeTown(size: CGFloat, in context: GraphicsContext) {
        let top = frame.onScreen(CGPoint(x: 34, y: 212))
        let x = camera.zoom < 1.3 ? max(8, top.x - 20 * weight) : top.x - 8 * weight
        drawText("Cape Town", size: size, isBold: true, anchor: .leading,
                 at: CGPoint(x: x, y: top.y - 5 * weight - size * 0.8), in: context)
    }

    /// How far a shared station stretches from its middle, so the name clears all of it.
    private func halfWidth(of station: String, side: LabelSide) -> CGFloat {
        let points = (MapLayout.points[station] ?? []).map(frame.onScreen)
        let values = side == .leading || side == .trailing ? points.map(\.x) : points.map(\.y)
        return ((values.max() ?? 0) - (values.min() ?? 0)) / 2
    }

    private func drawName(_ name: String, at point: CGPoint, side: LabelSide, size: CGFloat,
                          isBold: Bool, gap: CGFloat, in context: GraphicsContext) {
        var layer = context
        layer.translateBy(x: point.x, y: point.y)
        var anchor = UnitPoint.leading
        var offset = CGPoint.zero

        switch side {
        case .leading:
            anchor = .trailing
            offset.x = -gap
        case .trailing:
            offset.x = gap
        case .above:
            anchor = .center
            offset.y = -gap - size * 0.9
        case .below:
            anchor = .center
            offset.y = gap + size * 0.6
        case .belowLeading:
            anchor = .trailing
            offset = CGPoint(x: -gap * 0.8, y: gap * 0.75 + size * 0.5)
        case .tiltedUp:
            layer.translateBy(x: gap * 0.35, y: -gap * 0.75)
            layer.rotate(by: .degrees(-45))
        case .tiltedDownLeading:
            anchor = .trailing
            layer.translateBy(x: -gap * 0.35, y: gap * 0.75)
            layer.rotate(by: .degrees(-45))
        case .tiltedDownTrailing:
            layer.translateBy(x: gap * 0.35, y: gap * 0.75)
            layer.rotate(by: .degrees(45))
        case .upright:
            anchor = .center
            layer.translateBy(x: gap + size * 0.4, y: 0)
            layer.rotate(by: .degrees(-90))
        }
        drawText(name, size: size, isBold: isBold, anchor: anchor, at: offset, in: layer)
    }

    /// Text on a soft patch of background, so it stays readable where it crosses a line.
    private func drawText(_ string: String, size: CGFloat, isBold: Bool, anchor: UnitPoint,
                          at point: CGPoint, in context: GraphicsContext) {
        let text = context.resolve(
            Text(string)
                .font(.system(size: size, weight: isBold ? .bold : .medium))
                .foregroundStyle(isBold ? Theme.ink : Theme.secondary)
        )
        let measured = text.measure(in: CGSize(width: 400, height: 60))
        let box = CGRect(
            x: point.x - measured.width * anchor.x, y: point.y - measured.height * anchor.y,
            width: measured.width, height: measured.height
        )
        context.fill(Path(roundedRect: box.insetBy(dx: -2, dy: 1), cornerRadius: 3),
                     with: .color(Theme.background.opacity(0.75)))
        context.draw(text, at: point, anchor: anchor)
    }
}
