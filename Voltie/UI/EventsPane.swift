import SwiftUI
import UniformTypeIdentifiers

struct EventsPane: View {
    @EnvironmentObject private var store: ConfigStore
    @State private var selection: PowerEvent? = .pluggedIn

    var body: some View {
        HStack(spacing: 0) {
            List(PowerEvent.allCases, selection: $selection) { event in
                HStack {
                    Label(event.title, systemImage: event.symbol)
                    Spacer()
                    if !store.config[event: event].enabled {
                        Text("Off").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .tag(event)
            }
            .listStyle(.sidebar)
            .frame(width: 210)
            EventEditor(event: selection ?? .pluggedIn)
        }
    }
}

private struct EventEditor: View {
    let event: PowerEvent
    @EnvironmentObject private var store: ConfigStore

    var body: some View {
        let entry = $store.config[event: event]
        VStack(spacing: 0) {
            PreviewStage(style: nil, theme: nil, event: .constant(event), pickEvent: false)
            Form {
                Section {
                    Toggle("Enabled", isOn: entry.enabled)
                    TextField("Label", text: entry.label)
                    Picker("Animation", selection: entry.style) {
                        ForEach(Styles.all, id: \.id) { style in
                            Label(style.name, systemImage: style.symbol).tag(style.id)
                        }
                    }
                    Picker("Theme", selection: entry.theme) {
                        Text("Global (\(store.config.theme(nil).name))").tag(UUID?.none)
                        ForEach(store.config.themes) { theme in
                            Text(theme.name).tag(UUID?.some(theme.id))
                        }
                    }
                    LabeledContent("Sound") {
                        HStack {
                            Picker("Sound", selection: entry.sound) {
                                Text("None").tag(String?.none)
                                ForEach(store.config.soundGroups) { group in
                                    Section(group.name) {
                                        ForEach(group.sounds) { sound in
                                            Text(sound.title).tag(String?.some(sound.id))
                                        }
                                    }
                                }
                            }
                            .labelsHidden()
                            Button("Import…", action: importSound)
                        }
                    }
                    if event == .lowBattery {
                        Stepper("Trigger at \(store.config.thresholds.low)%", value: $store.config.thresholds.low, in: 1...99)
                    }
                    if event == .chargeLimit {
                        Stepper("Trigger at \(store.config.thresholds.limit)%", value: $store.config.thresholds.limit, in: 1...100)
                    }
                }
            }
            .formStyle(.grouped)
            PaneFooter(resetTitle: "Reset \(event.title)") {
                store.config[event: event] = .defaults(for: event)
                if event == .lowBattery { store.config.thresholds.low = Thresholds.defaults.low }
                if event == .chargeLimit { store.config.thresholds.limit = Thresholds.defaults.limit }
            }
        }
    }

    private func importSound() {
        guard let url = Panels.open([.audio]), let sound = try? store.addSound(from: url) else { return }
        store.config[event: event].sound = sound.id
    }
}
