import SwiftUI

struct StylesPane: View {
    @State private var selection: String? = Styles.all.first?.id

    var body: some View {
        HStack(spacing: 0) {
            List(Styles.all, id: \.id, selection: $selection) { style in
                Label(style.name, systemImage: style.symbol).tag(style.id)
            }
            .listStyle(.sidebar)
            .frame(width: 190)
            StyleEditor(style: Styles.style(selection ?? NotchPop.id))
        }
    }
}

private struct StyleEditor: View {
    let style: any OverlayStyle
    @EnvironmentObject private var store: ConfigStore
    @Environment(\.appActions) private var actions

    var body: some View {
        let config = $store.config[style: style.id]
        VStack(spacing: 0) {
            Form {
                Section("Timing") {
                    ValueSlider(title: "Duration", value: config.duration, range: 0.5...8, step: 0.1) { String(format: "%.1fs", $0) }
                    ValueSlider(title: "Speed", value: config.speed, range: 0.25...3) { String(format: "%.2f×", $0) }
                }
                Section("Look") {
                    ValueSlider(title: "Intensity", value: config.intensity, range: 0...1) { "\(Int($0 * 100))%" }
                    ValueSlider(title: "Opacity", value: config.opacity, range: 0.1...1) { "\(Int($0 * 100))%" }
                    ValueSlider(title: "Size", value: config.size, range: 0.5...2.5) { String(format: "%.2f×", $0) }
                    if style.positions.count > 1 {
                        Picker("Position", selection: config.position) {
                            ForEach(style.positions) { Text($0.title).tag($0) }
                        }
                    }
                }
                Section {
                    HStack {
                        Button("Use for All Events") { store.config.setStyleForAllEvents(style.id) }
                        Spacer()
                        ForEach(PowerEvent.allCases) { event in
                            Button {
                                actions.preview(event, style: style.id)
                            } label: {
                                Image(systemName: event.symbol)
                            }
                            .help("Preview \(event.title)")
                        }
                    }
                }
            }
            .formStyle(.grouped)
            PaneFooter(resetTitle: "Reset \(style.name)") {
                store.config[style: style.id] = style.defaults
            }
        }
    }
}
