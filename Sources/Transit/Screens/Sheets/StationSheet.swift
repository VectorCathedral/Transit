import SwiftUI

/// One station: its lines, its next trains, and a button to make it the rider's stop.
struct StationSheet: View {
    let station: String

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(RailNetwork.lines(serving: station)) { line in
                        HStack(spacing: 8) {
                            LinePill(line: line)
                            Text(RailNetwork.line(line).name)
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                    ArrivalList(
                        arrivals: Array(model.trips.arrivals(at: station, boardable: true).prefix(4)),
                        emptyMessage: "No trains on the way here."
                    ) { trip in
                        model.openTrip(trip)
                    }
                    if station == model.homeStation {
                        Text("This is your stop.")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    } else {
                        WideButton(title: "Make this my stop") {
                            model.homeStation = station
                            dismiss()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .navigationTitle(station)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
