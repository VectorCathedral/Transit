import SwiftUI

/// Sets the times at a stop, or how long to stay there.
struct StopTimeSheet: View {
    let editor: StopTimeEditor

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var from: Date
    @State private var until: Date
    @State private var showsError = false

    init(editor: StopTimeEditor) {
        self.editor = editor
        _from = State(initialValue: editor.from)
        _until = State(initialValue: editor.until)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    times
                    Text("Or choose how long to stay")
                        .font(.headline)
                        .padding(.top, 10)
                    lengths
                }
                .foregroundStyle(Theme.ink)
                .padding(16)
            }
            .background(Theme.background)
            .navigationTitle("Time at \(editor.station)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var times: some View {
        VStack(spacing: 0) {
            picker("From", selection: $from)
            Divider().overlay(Theme.rule)
            picker("Until", selection: $until)
        }
        .padding(.horizontal, 16)
        .cardStyle()

        if showsError {
            Text("The second time needs to be later than the first.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.late)
        }

        Button {
            if model.setTimes(from: from, until: until, at: editor.index) {
                dismiss()
            } else {
                showsError = true
            }
        } label: {
            Text("Set these times")
                .font(.callout.weight(.bold))
                .foregroundStyle(Theme.onInk)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Theme.ink, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        Text(explanation)
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var explanation: String {
        let rule = "You get there by the first time and leave after the second."
        guard model.isSample else { return rule }
        let speed = model.sampleSpeed > 1 ? " and runs \(Int(model.sampleSpeed))× faster than real life" : ""
        return "\(rule) The sample clock says \(Wording.clock(model.now))\(speed)."
    }

    private func picker(_ title: String, selection: Binding<Date>) -> some View {
        DatePicker(title, selection: selection, displayedComponents: .hourAndMinute)
            // The rest of the planner shows 24-hour times.
            .environment(\.locale, Locale(identifier: "en_GB"))
            .font(.callout.weight(.semibold))
            .frame(minHeight: 54)
    }

    private var lengths: some View {
        VStack(spacing: 0) {
            lengthRow("Just passing through", time: .passingThrough)
            ForEach(StopTime.lengths, id: \.self) { minutes in
                Divider().overlay(Theme.rule)
                lengthRow("At least \(Wording.eta(Double(minutes) * 60))", time: .atLeast(minutes: minutes))
            }
        }
        .padding(.horizontal, 16)
        .cardStyle()
    }

    private func lengthRow(_ title: String, time: StopTime) -> some View {
        Button {
            model.setTime(time, at: editor.index)
            dismiss()
        } label: {
            HStack {
                Text(title).font(.callout)
                Spacer(minLength: 8)
                if time == editor.time {
                    Image(systemName: "checkmark").fontWeight(.semibold)
                }
            }
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(time == editor.time ? .isSelected : [])
    }
}
