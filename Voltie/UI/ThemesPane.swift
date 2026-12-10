import SwiftUI

struct ThemesPane: View {
    @EnvironmentObject private var store: ConfigStore
    @State private var selection: UUID?

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(store.config.themes, selection: $selection) { theme in
                    ThemeRow(theme: theme, active: theme.id == store.config.activeTheme).tag(theme.id)
                }
                .listStyle(.sidebar)
                HStack(spacing: 4) {
                    Button {
                        add(store.config.theme(selection).copy(named: "Custom"))
                    } label: {
                        Image(systemName: "plus")
                    }
                    .help("New theme")
                    Button {
                        let source = store.config.theme(selection)
                        add(source.copy(named: source.name + " Copy"))
                    } label: {
                        Image(systemName: "plus.square.on.square")
                    }
                    .help("Duplicate theme")
                    Button {
                        if let id = selection {
                            store.config.deleteTheme(id)
                            selection = store.config.activeTheme
                        }
                    } label: {
                        Image(systemName: "minus")
                    }
                    .help("Delete theme")
                    .disabled(store.config.themes.count < 2)
                    Spacer()
                }
                .buttonStyle(.borderless)
                .padding(8)
            }
            .frame(width: 210)
            ThemeEditor(id: selection ?? store.config.activeTheme)
        }
        .onAppear {
            if selection == nil { selection = store.config.activeTheme }
        }
    }

    private func add(_ theme: Theme) {
        store.config.themes.append(theme)
        selection = theme.id
    }
}

private struct ThemeRow: View {
    let theme: Theme
    let active: Bool

    var body: some View {
        HStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: theme.gradient.map { Color(nsColor: $0.nsColor) }, startPoint: .leading, endPoint: .trailing))
                .frame(width: 28, height: 14)
            Text(theme.name)
            Spacer()
            if active {
                Image(systemName: "checkmark").foregroundStyle(.secondary)
            }
        }
    }
}

private struct ThemeEditor: View {
    let id: UUID
    @EnvironmentObject private var store: ConfigStore
    @State private var event: PowerEvent = .pluggedIn

    var body: some View {
        let theme = $store.config[theme: id]
        VStack(spacing: 0) {
            PreviewStage(style: nil, theme: id, event: $event)
            Form {
                Section {
                    TextField("Name", text: theme.name)
                    LabeledContent("Active") {
                        Toggle("Active", isOn: Binding(
                            get: { store.config.activeTheme == id },
                            set: { if $0 { store.config.activeTheme = id } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                    }
                }
                Section("Gradient") {
                        LabeledContent("Stops") {
                        HStack {
                            ForEach(theme.wrappedValue.gradient.indices, id: \.self) { index in
                                ColorPicker("Stop \(index + 1)", selection: theme.gradient[index].color, supportsOpacity: true)
                                    .labelsHidden()
                            }
                            Button {
                                theme.wrappedValue.gradient.append(theme.wrappedValue.gradient.last ?? RGBA(0xFFFFFF))
                            } label: {
                                Image(systemName: "plus.circle")
                            }
                            .buttonStyle(.borderless)
                            .disabled(theme.wrappedValue.gradient.count >= 6)
                            Button {
                                theme.wrappedValue.gradient.removeLast()
                            } label: {
                                Image(systemName: "minus.circle")
                            }
                            .buttonStyle(.borderless)
                            .disabled(theme.wrappedValue.gradient.count <= 1)
                        }
                    }
                }
                Section("Surface & Glow") {
                    ColorPicker("Background", selection: theme.background.color, supportsOpacity: true)
                    ColorPicker("Glow Color", selection: theme.glow.color, supportsOpacity: true)
                    ValueSlider(title: "Glow Radius", value: theme.glowRadius, range: 0...60, step: 1) { "\(Int($0))pt" }
                    ValueSlider(title: "Glow Strength", value: theme.glowStrength, range: 0...1) { "\(Int($0 * 100))%" }
                }
            }
            .formStyle(.grouped)
            PaneFooter(resetTitle: "Restore Built-in Themes") {
                store.config.restorePresetThemes()
            }
        }
    }
}
