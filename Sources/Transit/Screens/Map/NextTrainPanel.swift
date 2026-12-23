import SwiftUI

/// The card at the bottom of the map. Pull it up for every train heading to the rider's stop.
struct NextTrainPanel: View {
    @Environment(AppModel.self) private var model
    @Binding var isOpen: Bool

    var body: some View {
        VStack(spacing: 0) {
            handle
            summary
            if isOpen {
                Divider().overlay(Theme.rule)
                upcoming
                    .transition(.opacity)
            }
        }
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                .fill(Theme.card)
                .shadow(color: .black.opacity(0.10), radius: 15, y: -4)
                .ignoresSafeArea(edges: .bottom)
        }
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                withAnimation(.snappy) { isOpen = value.translation.height < 0 }
            }
        )
    }

    private var handle: some View {
        Button {
            withAnimation(.snappy) { isOpen.toggle() }
        } label: {
            Capsule()
                .fill(Theme.tertiary.opacity(0.4))
                .frame(width: 36, height: 5)
                .frame(maxWidth: .infinity, minHeight: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOpen ? "Show fewer trains" : "Show more trains")
    }

    // MARK: The train being followed

    @ViewBuilder
    private var summary: some View {
        if let trip = model.focusTrip, let target = model.focusTarget {
            Button {
                model.tab = .trip
            } label: {
                VStack(spacing: 14) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("To \(trip.destination)")
                                .font(.title3.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            HStack(spacing: 8) {
                                LinePill(line: trip.line)
                                Text(caption(for: trip, target: target))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 8)
                        Countdown(seconds: target.secondsAway)
                    }
                    StopStrip(trip: trip, homeStation: model.homeStation)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Shows every stop on this trip")
        } else if model.status == .loading {
            ProgressView("Finding trains")
                .frame(maxWidth: .infinity, minHeight: 96)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("No trains on the way").font(.title3.bold())
                Text("Nothing is heading for \(model.homeStation) right now")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    private func caption(for trip: Trip, target: Call) -> String {
        let train = "\(RailNetwork.line(trip.line).name), train \(trip.trainNumber)"
        return target.station == model.homeStation ? train : "\(train) · next \(target.station)"
    }

    // MARK: Everything else on the way

    private var upcoming: some View {
        @Bindable var model = model

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Next at \(model.homeStation)").font(.headline)
                Spacer()
                if model.isFollowingChosenTrain {
                    Button("Follow next train") { model.followNextTrain() }
                        .font(.footnote.weight(.semibold))
                }
            }
            Picker("Direction", selection: $model.directionFilter) {
                Text("Both").tag(Direction?.none)
                ForEach(Direction.allCases) { direction in
                    Text(direction.label).tag(Direction?.some(direction))
                }
            }
            .pickerStyle(.segmented)

            ScrollView {
                ArrivalList(
                    arrivals: Array(model.arrivals.prefix(8)),
                    emptyMessage: "No trains this way at the moment."
                ) { trip in
                    model.follow(trip)
                    withAnimation(.snappy) { isOpen = false }
                }
            }
            .frame(height: 236)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }
}
