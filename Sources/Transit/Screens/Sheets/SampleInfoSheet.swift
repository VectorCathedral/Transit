import SwiftUI

/// Explains that the trains are simulated, and lets you speed them up.
struct SampleInfoSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        VStack(alignment: .leading, spacing: 16) {
            Text("Sample data").font(.title2.bold())
            Text("These \(SampleTrain.all.count) trains are simulated. No tracking boxes are on real trains yet, so please don't plan a journey with this.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Sample speed").font(.headline)
            Picker("Sample speed", selection: $model.sampleSpeed) {
                Text("Real time").tag(1.0)
                Text("10×").tag(10.0)
                Text("60×").tag(60.0)
            }
            .pickerStyle(.segmented)
        }
        .foregroundStyle(Theme.ink)
        .padding(20)
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(290)])
        .presentationDragIndicator(.visible)
    }
}
