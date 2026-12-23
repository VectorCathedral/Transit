import SwiftUI

/// A searchable list of every station, for choosing the rider's stop or either end of a trip.
struct StopPicker: View {
    let choice: StationChoice

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [String] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return RailNetwork.stations }
        return RailNetwork.stations.filter { $0.localizedStandardContains(text) }
    }

    var body: some View {
        NavigationStack {
            List(results, id: \.self) { station in
                Button {
                    model.choose(station, for: choice)
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        Text(station).foregroundStyle(Theme.ink)
                        Spacer(minLength: 8)
                        ForEach(RailNetwork.lines(serving: station)) { line in
                            Circle().fill(line.color).frame(width: 9, height: 9)
                        }
                        if station == model.station(for: choice) {
                            Image(systemName: "checkmark").fontWeight(.semibold)
                        }
                    }
                }
                .accessibilityAddTraits(station == model.station(for: choice) ? .isSelected : [])
            }
            .listStyle(.plain)
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .searchable(
                text: $query, placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search \(RailNetwork.stations.count) stations"
            )
            .navigationTitle(choice.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
