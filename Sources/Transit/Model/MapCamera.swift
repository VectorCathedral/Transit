import Foundation

/// How far the map is zoomed in and which part is showing.
struct MapCamera: Equatable, Sendable {
    static let maximumZoom: CGFloat = 5

    /// 1 shows the whole network.
    var zoom: CGFloat = 1
    var pan: CGSize = .zero

    /// Zooms while keeping whatever is under `anchor` in the same place on screen.
    func zoomed(to newZoom: CGFloat, around anchor: CGPoint, in viewport: CGRect) -> MapCamera {
        let limited = min(max(newZoom, 1), Self.maximumZoom)
        let ratio = limited / zoom
        let dx = anchor.x - viewport.midX, dy = anchor.y - viewport.midY
        return MapCamera(zoom: limited, pan: CGSize(
            width: dx - (dx - pan.width) * ratio,
            height: dy - (dy - pan.height) * ratio
        )).limited(to: viewport)
    }

    func panned(by translation: CGSize, in viewport: CGRect) -> MapCamera {
        MapCamera(zoom: zoom, pan: CGSize(
            width: pan.width + translation.width,
            height: pan.height + translation.height
        )).limited(to: viewport)
    }

    /// Centres a point on the map.
    static func centered(on point: CGPoint, zoom: CGFloat, in viewport: CGRect) -> MapCamera {
        let scale = MapFrame.fitScale(in: viewport) * zoom
        return MapCamera(zoom: zoom, pan: CGSize(
            width: (MapLayout.bounds.midX - point.x) * scale,
            height: (MapLayout.bounds.midY - point.y) * scale
        )).limited(to: viewport)
    }

    /// Stops the map from being dragged off the screen.
    private func limited(to viewport: CGRect) -> MapCamera {
        let scale = MapFrame.fitScale(in: viewport) * zoom
        let spareX = max(0, (MapLayout.bounds.width * scale - viewport.width) / 2 + 40)
        let spareY = max(0, (MapLayout.bounds.height * scale - viewport.height) / 2 + 40)
        let allowance: CGFloat = zoom > 1.01 ? 1 : 0
        return MapCamera(zoom: zoom, pan: CGSize(
            width: min(max(pan.width, -spareX * allowance), spareX * allowance),
            height: min(max(pan.height, -spareY * allowance), spareY * allowance)
        ))
    }
}

/// Converts between map units and points on the screen.
struct MapFrame: Equatable, Sendable {
    /// The part of the screen not covered by the cards at the top and bottom.
    let viewport: CGRect
    let camera: MapCamera

    static func fitScale(in viewport: CGRect) -> CGFloat {
        max(0.1, min(viewport.width / MapLayout.bounds.width, viewport.height / MapLayout.bounds.height))
    }

    var scale: CGFloat { Self.fitScale(in: viewport) * camera.zoom }

    /// Close enough in to name every station.
    var showsEveryStation: Bool { scale >= 2.1 }

    func onScreen(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: viewport.midX + camera.pan.width + (point.x - MapLayout.bounds.midX) * scale,
            y: viewport.midY + camera.pan.height + (point.y - MapLayout.bounds.midY) * scale
        )
    }

    /// The station nearest to a tap, if one is close enough.
    func station(near tap: CGPoint, within reach: CGFloat = 24) -> String? {
        var best: (station: String, distance: CGFloat)?
        for (station, points) in MapLayout.points {
            for point in points {
                let place = onScreen(point)
                let distance = hypot(place.x - tap.x, place.y - tap.y)
                if distance <= reach, distance < best?.distance ?? .infinity {
                    best = (station, distance)
                }
            }
        }
        return best?.station
    }
}
