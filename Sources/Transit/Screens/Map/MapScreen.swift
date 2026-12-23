import SwiftUI

/// The live map with the stop card on top and the next train at the bottom.
struct MapScreen: View {
    @Environment(AppModel.self) private var model
    @State private var camera = MapCamera()
    @State private var viewport = CGRect(x: 0, y: 160, width: 390, height: 420)
    @State private var isPanelOpen = false

    var body: some View {
        RailMapView(camera: $camera, viewport: $viewport, holdsStill: isPanelOpen)
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 8) {
                    StopCard()
                        .padding(.horizontal, 16)
                    if model.status == .offline {
                        OfflineBanner()
                            .padding(.horizontal, 16)
                    }
                    LineFilterBar()
                }
                .padding(.top, 4)
                .padding(.bottom, 6)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                NextTrainPanel(isOpen: $isPanelOpen)
                    .overlay(alignment: .topTrailing) {
                        // Floats just above the card without taking space from the map.
                        zoomButton
                            .padding(.trailing, 16)
                            .offset(y: -56)
                    }
            }
            .background(Theme.background)
            .onChange(of: model.lineFilter) { _, filter in
                if filter != nil { withAnimation(.snappy) { camera = MapCamera() } }
            }
    }

    private var isZoomedIn: Bool { camera.zoom > 1.05 }

    /// Jumps to the train being followed, or back out to the whole network.
    private var zoomButton: some View {
        Button {
            withAnimation(.snappy) {
                if !isZoomedIn, let trip = model.focusTrip, let place = MapLayout.place(of: trip) {
                    let zoom = min(MapCamera.maximumZoom, 2.7 / MapFrame.fitScale(in: viewport))
                    camera = .centered(on: place.point, zoom: zoom, in: viewport)
                } else {
                    camera = MapCamera()
                }
            }
        } label: {
            Image(systemName: isZoomedIn ? "arrow.down.right.and.arrow.up.left" : "scope")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: Circle())
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isZoomedIn ? "Show the whole network" : "Zoom in on your train")
    }
}

/// The card at the top with the rider's own station.
private struct StopCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 10) {
            Button {
                model.isChoosingStop = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 18, weight: .medium))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Your stop")
                            .font(.caption)
                            .foregroundStyle(Theme.tertiary)
                        Text(model.homeStation)
                            .font(.callout.weight(.bold))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .accessibilityHint("Changes your stop")

            if model.isSample {
                Button {
                    model.isShowingSampleInfo = true
                } label: {
                    Text("Sample data")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .background(Theme.fill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .frame(height: 54)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
    }
}

/// Buttons that show one line and fade the others.
private struct LineFilterBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ChipButton(title: "All lines", isSelected: model.lineFilter == nil) {
                    model.lineFilter = nil
                }
                ForEach(RailNetwork.lines) { line in
                    ChipButton(title: line.shortName, dot: line.id.color,
                               isSelected: model.lineFilter == line.id) {
                        model.lineFilter = model.lineFilter == line.id ? nil : line.id
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }
}
