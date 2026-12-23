import SwiftUI

/// The three tabs, plus the sheets that any of them can open.
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        TabView(selection: $model.tab) {
            Tab("Map", systemImage: "map", value: AppTab.map) {
                MapScreen()
            }
            Tab("Lines", systemImage: "list.bullet", value: AppTab.lines) {
                LinesScreen()
            }
            Tab("Trip", systemImage: "tram", value: AppTab.trip) {
                TripScreen()
            }
        }
        .tint(Theme.ink)
        .task { await model.run() }
        .sheet(item: $model.choosing) { choice in
            StopPicker(choice: choice)
        }
        .sheet(item: $model.openStation) { selection in
            StationSheet(station: selection.name)
        }
        .sheet(item: $model.stopTimeEditor) { editor in
            StopTimeSheet(editor: editor)
        }
        .sheet(isPresented: $model.isShowingSampleInfo) {
            SampleInfoSheet()
        }
        .sensoryFeedback(.selection, trigger: model.lineFilter)
        .sensoryFeedback(.selection, trigger: model.followedTripID)
        .sensoryFeedback(.success, trigger: model.homeStation)
    }
}
