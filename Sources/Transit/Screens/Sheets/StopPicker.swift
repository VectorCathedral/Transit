import SwiftUI

/// A searchable list of every station, for choosing the rider's own stop.
struct StopPicker: View {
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
                    model.homeStation = station
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        Text(station).foregroundStyle(Theme.ink)
                        Spacer(minLength: 8)
                        ForEach(RailNetwork.lines(serving: station)) { line in
                            Circle().fill(line.color).frame(width: 9, height: 9)
                        }
                        if station == model.homeStation {
                            Image(systemName: "checkmark").fontWeight(.semibold)
                        }
                    }
                }
                .accessibilityAddTraits(station == model.homeStation ? .isSelected : [])
            }
            .listStyle(.plain)
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .searchable(
                text: $query, placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search \(RailNetwork.stations.count) stations"
            )
            .navigationTitle("Choose your stop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
