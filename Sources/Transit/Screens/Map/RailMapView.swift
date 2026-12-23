import SwiftUI

/// The rail diagram with the trains on it. Pinch to zoom, drag to move, and tap a train to
/// follow it. Zoomed in, tapping a station opens its details.
struct RailMapView: View {
    @Environment(AppModel.self) private var model
    @Binding var camera: MapCamera
    /// The part of the screen that no card is covering.
    @Binding var viewport: CGRect
    /// True while the bottom card is open, so the map doesn't shrink behind it.
    let holdsStill: Bool

    /// Where the map was when a pinch began.
    @State private var pinchStart: MapCamera?
    @State private var dragSoFar: DragSoFar?

    private struct DragSoFar {
        let start: CGPoint
        let translation: CGSize
    }

    var body: some View {
        GeometryReader { geo in
            let visible = CGRect(
                x: geo.safeAreaInsets.leading + 4, y: geo.safeAreaInsets.top,
                width: max(1, geo.size.width - 8), height: max(1, geo.size.height)
            )

            ZStack(alignment: .topLeading) {
                NetworkCanvas(camera: camera, viewport: viewport, filter: model.lineFilter,
                              homeStation: model.homeStation)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { location in
                        withAnimation(.snappy) {
                            camera = camera.zoomed(to: camera.zoom * 2.2, around: location, in: viewport)
                        }
                    }
                    .onTapGesture { location in
                        openStation(at: location)
                    }

                ForEach(model.trips.running) { trip in
                    marker(for: trip)
                }
            }
            .ignoresSafeArea()
            .gesture(drag.simultaneously(with: pinch))
            .onChange(of: visible, initial: true) { _, new in
                if !holdsStill { viewport = new }
            }
        }
    }

    private var isMovingMap: Bool { pinchStart != nil || dragSoFar != nil }

    private var frame: MapFrame { MapFrame(viewport: viewport, camera: camera) }

    @ViewBuilder
    private func marker(for trip: Trip) -> some View {
        if let place = MapLayout.place(of: trip) {
            let position = frame.onScreen(place.point)
            let isFaded = model.lineFilter != nil && model.lineFilter != trip.line
            let isFocused = trip.id == model.focusTrip?.id

            Button {
                model.follow(trip)
            } label: {
                TrainMarker(
                    trip: trip,
                    angle: place.angle,
                    countdown: isFocused && !isFaded ? model.focusTarget?.secondsAway : nil,
                    isFocused: isFocused,
                    showsCountdownAfter: position.x < 92
                )
            }
            .buttonStyle(.plain)
            .opacity(isFaded ? 0.14 : 1)
            .position(position)
            // Glide between updates, but keep up with the finger during a pinch or drag.
            .animation(isMovingMap ? nil : .linear(duration: 1), value: place.point)
            .zIndex(isFocused ? 1 : 0)
        }
    }

    private func openStation(at location: CGPoint) {
        guard frame.showsEveryStation, let station = frame.station(near: location) else { return }
        model.openStation = StationSelection(name: station)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                // Move by the change since last time. That way a drag that turns into a pinch
                // and back again never makes the map jump.
                if let dragSoFar, dragSoFar.start == value.startLocation, pinchStart == nil {
                    let step = CGSize(width: value.translation.width - dragSoFar.translation.width,
                                      height: value.translation.height - dragSoFar.translation.height)
                    camera = camera.panned(by: step, in: viewport)
                }
                dragSoFar = DragSoFar(start: value.startLocation, translation: value.translation)
            }
            .onEnded { _ in dragSoFar = nil }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? camera
                pinchStart = start
                camera = start.zoomed(to: start.zoom * value.magnification,
                                      around: value.startLocation, in: viewport)
            }
            .onEnded { _ in pinchStart = nil }
    }
}
