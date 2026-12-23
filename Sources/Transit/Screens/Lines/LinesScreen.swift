import SwiftUI

/// All five lines and how many trains are on each.
struct LinesScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                    if model.status == .offline { OfflineBanner() }
                    nextTrain
                    VStack(spacing: 0) {
                        ForEach(RailNetwork.lines) { line in
                            if line.id != RailNetwork.lines.first?.id {
                                Divider().overlay(Theme.rule)
                            }
                            NavigationLink(value: line.id) {
                                LineRow(line: line, trainCount: model.trips.running(on: line.id).count)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .cardStyle()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Theme.background)
            .navigationTitle("Lines")
            .navigationDestination(for: LineID.self) { id in
                LineDetailScreen(line: RailNetwork.line(id))
            }
        }
    }

    private var subtitle: String {
        let count = Wording.trains(model.trips.running.count)
        return model.isSample ? "\(count) running in this sample" : "\(count) running"
    }

    @ViewBuilder
    private var nextTrain: some View {
        if let trip = model.focusTrip, let target = model.focusTarget {
            Button {
                model.tab = .trip
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(model.isFollowingChosenTrain ? "Your train" : "Your next train")
                            .font(.headline)
                        HStack(spacing: 8) {
                            LinePill(line: trip.line)
                            Text("\(RailNetwork.line(trip.line).name) to \(target.station)")
                                .font(.footnote)
                                .opacity(0.82)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    Countdown(seconds: target.secondsAway, size: 36)
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(Theme.hero, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct LineRow: View {
    let line: RailLine
    let trainCount: Int

    var body: some View {
        HStack(spacing: 14) {
            Capsule()
                .fill(line.id.color)
                .frame(width: 8, height: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(line.name)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(line.summary)
                    .font(.footnote)
                    .foregroundStyle(Theme.tertiary)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            Text(Wording.trains(trainCount))
                .font(.footnote)
                .foregroundStyle(Theme.tertiary)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.tertiary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 78)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
