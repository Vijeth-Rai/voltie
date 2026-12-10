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
                    ForEach(SoundTheme.all) { theme in
                        SoundThemeRow(theme: theme, selected: store.config.soundTheme == theme) {
                            store.config.applySoundTheme(theme)
                            preview(theme)
                        } play: {
                            preview(theme)
                        }
                    }
                } header: {
                    Text("Sound Theme")
                } footer: {
                    Text(store.config.soundTheme == nil
                        ? "Your events use a custom mix. Pick a theme to set all four sounds at once."
                        : "Sets the sound for all four events. You can still change any event's sound in Events.")
                        .foregroundStyle(.secondary)
                }
                Section {
                    ForEach(store.config.soundGroups) { group in
                        DisclosureGroup(group.name) {
                            ForEach(group.sounds) { sound in
                                SoundRow(sound: sound) {
                                    actions.playSound(sound.url)
                                } remove: {
                                    if let custom = store.config.customSounds.first(where: { $0.id == sound.id }) {
                                        store.removeSound(custom)
                                    }
                                }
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
                store.config.applySoundTheme(.classic)
            }
        }
    }

    private func preview(_ theme: SoundTheme) {
        actions.playSounds(PowerEvent.allCases.compactMap { store.config.soundURL(theme.sounds[$0]) })
    }
}

private struct SoundThemeRow: View {
    let theme: SoundTheme
    let selected: Bool
    let choose: () -> Void
    let play: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: choose) {
                HStack(spacing: 12) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(theme.name)
                        Text(theme.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button(action: play) {
                Image(systemName: "play.circle")
                    .font(.title3)
            }
            .buttonStyle(.borderless)
            .help("Play all four sounds")
        }
    }
}

private struct SoundRow: View {
    let sound: SoundOption
    let play: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack {
            Image(systemName: sound.isCustom ? "music.note" : "waveform")
                .foregroundStyle(.secondary)
                .frame(width: 18)
            Text(sound.title)
            Spacer()
            Button(action: play) {
                Image(systemName: "play.circle")
            }
            .buttonStyle(.borderless)
            if sound.isCustom {
                Button(role: .destructive, action: remove) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }
        }
    }
}
