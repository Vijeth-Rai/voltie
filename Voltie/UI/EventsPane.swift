import SwiftUI
import UniformTypeIdentifiers

struct EventsPane: View {
    @EnvironmentObject private var store: ConfigStore

    var body: some View {
        VStack(spacing: 0) {
            Form {
                ForEach(PowerEvent.allCases) { event in
                    Section {
                        EventEditor(event: event)
                    } header: {
                        Label(event.title, systemImage: event.symbol)
                    }
                }
            }
            .formStyle(.grouped)
            PaneFooter {
                store.config.events = Config.defaultEvents
                store.config.thresholds = .defaults
            }
        }
    }
}

private struct EventEditor: View {
    let event: PowerEvent
    @EnvironmentObject private var store: ConfigStore
    @Environment(\.appActions) private var actions

    var body: some View {
        let entry = $store.config[event: event]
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
                    ForEach(store.config.sounds) { sound in
                        Text(sound.name).tag(String?.some(sound.id))
                    }
                }
                .labelsHidden()
                Button("Import…") { importSound() }
            }
        }
        if event == .lowBattery {
            Stepper("Trigger at \(store.config.thresholds.low)%", value: $store.config.thresholds.low, in: 1...99)
        }
        if event == .chargeLimit {
            Stepper("Trigger at \(store.config.thresholds.limit)%", value: $store.config.thresholds.limit, in: 1...100)
        }
        HStack {
            Spacer()
            Button {
                actions.preview(event)
            } label: {
                Label("Preview", systemImage: "play.fill")
            }
        }
    }

    private func importSound() {
        guard let url = Panels.open([.audio]), let sound = try? store.addSound(from: url) else { return }
        store.config[event: event].sound = sound.id
    }
}
