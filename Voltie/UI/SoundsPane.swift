import SwiftUI

struct SoundsPane: View {
    @EnvironmentObject private var store: ConfigStore
    @Environment(\.appActions) private var actions

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Output") {
                    Toggle("Mute All Sounds", isOn: $store.config.audio.muted)
                    ValueSlider(title: "Volume", value: $store.config.audio.volume, range: 0...1) { "\(Int($0 * 100))%" }
                }
                Section {
                    ForEach(store.config.sounds) { sound in
                        HStack {
                            Image(systemName: sound.isCustom ? "music.note" : "waveform")
                                .foregroundStyle(.secondary)
                                .frame(width: 18)
                            Text(sound.name)
                            Spacer()
                            Button {
                                actions.playSound(sound.url)
                            } label: {
                                Image(systemName: "play.circle")
                            }
                            .buttonStyle(.borderless)
                            if let custom = store.config.customSounds.first(where: { $0.id == sound.id }) {
                                Button(role: .destructive) {
                                    store.removeSound(custom)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                } header: {
                    Text("Library")
                } footer: {
                    HStack {
                        Spacer()
                        Button("Import Sound…") {
                            if let url = Panels.open([.audio]) {
                                _ = try? store.addSound(from: url)
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            PaneFooter {
                store.config.audio = .defaults
                for event in PowerEvent.allCases {
                    store.config[event: event].sound = EventConfig.defaults(for: event).sound
                }
            }
        }
    }
}
