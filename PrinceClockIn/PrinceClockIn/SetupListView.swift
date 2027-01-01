import PrinceClockInCore
import SwiftUI

/// No login tracked and some found: every found login by cloud with a checkbox and a session
/// length, Launch at login, and the button that tracks the ticked ones. The rows scroll past
/// `rowsHeight`, following keyboard focus; everything else stays in view.
struct SetupListView: View {
    @Binding var list: SetupList
    let rowsHeight: Double
    /// The rows' full height as drawn, which `rowsHeight` is worked out from.
    @Binding var contentHeight: CGFloat
    let defaults: PanelDefaults
    let focus: FocusState<PanelFocus?>.Binding
    let track: ([Login]) -> Void
    let addCustomLogin: () -> Void

    var body: some View {
        let logins = list.logins(locale: .current)
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(SetupList.title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(SetupList.prompt)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            ScrollViewReader { scroller in
                ScrollView {
                    rows
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: rowsHeight)
                // Else Tab sorts the clipped rows, by position, among the controls under the list.
                .focusSection()
                // A scroll view doesn't scroll to keyboard focus by itself.
                .onChange(of: focus.wrappedValue) { _, focused in
                    if let row = focused?.setupRow { scroller.scrollTo(row) }
                }
            }
            SettingsNote(SetupList.noTimerNote)
            LaunchAtLoginToggle()
            HStack {
                Button("Add a custom login…", action: addCustomLogin)
                    .buttonStyle(.link)
                    .foregroundStyle(Color("Link"))
                Spacer()
                Button(list.buttonTitle) {
                    if let logins { track(logins) }
                }
                .prominent(defaults.prominent == .trackLogins)
                .returnKey(defaults.onReturn == .trackLogins)
                .disabled(logins == nil)
            }
        }
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(list.sections) { section in
                VStack(alignment: .leading, spacing: 6) {
                    Text(section.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(section.rows, id: \.self) { index in
                        SetupRowView(row: $list.rows[index], focus: focus)
                            .id(list.rows[index].id)
                    }
                }
            }
        }
    }
}

/// A found login: its checkbox and name, its Session Length pop-up, and under Custom… an hours
/// field with why its text can't be used.
private struct SetupRowView: View {
    @Binding var row: SetupRow
    let focus: FocusState<PanelFocus?>.Binding

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack {
                Toggle(isOn: $row.isTicked) {
                    Text(row.name)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .toggleStyle(.checkbox)
                .focused(focus, equals: .setupTick(row.id))
                .help(row.name)
                Spacer(minLength: 8)
                SessionLengthPopUp(title: "Session length for \(row.name)", selection: $row.sessionLength)
                    .labelsHidden()
                    .fixedSize()
                    .focused(focus, equals: .setupLength(row.id))
            }
            if row.sessionLength == .custom {
                HStack(spacing: 4) {
                    NumberField(label: "Session length in hours for \(row.name)", text: $row.customHours, prompt: "Hours")
                        .focused(focus, equals: .setupHours(row.id))
                    Text("hours")
                }
                if let refusal = row.refusal(locale: .current) {
                    Text(refusal.message)
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .font(.callout)
    }
}
