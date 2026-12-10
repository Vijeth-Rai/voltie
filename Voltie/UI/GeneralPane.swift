import SwiftUI
import UniformTypeIdentifiers

struct GeneralPane: View {
    @EnvironmentObject private var store: ConfigStore
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var confirmReset = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Startup") {
                    Toggle("Launch at Login", isOn: Binding(
                        get: { launchAtLogin },
                        set: { enabled in
                            do {
                                try LaunchAtLogin.set(enabled)
                            } catch {
                                self.error = error.localizedDescription
                            }
                            launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    ))
                    Picker("Menu Bar Icon", selection: $store.config.menuIcon) {
                        ForEach(Config.menuIcons, id: \.self) { symbol in
                            Image(systemName: symbol).tag(symbol)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                DisplaysSection()
                QuietSection()
                Section("Settings File") {
                    HStack {
                        Button("Import…", action: importConfig)
                        Button("Export…", action: exportConfig)
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([Storage.configFile])
                        }
                        Spacer()
                    }
                }
            }
            .formStyle(.grouped)
            PaneFooter(resetTitle: "Reset Everything") {
                confirmReset = true
            }
        }
        .confirmationDialog("Reset every Voltie setting to its default?", isPresented: $confirmReset) {
            Button("Reset Everything", role: .destructive) { store.reset() }
        }
        .alert("Voltie", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private func importConfig() {
        guard let url = Panels.open([.json]) else { return }
        do {
            try store.importConfig(from: url)
        } catch {
            self.error = "Couldn't import settings: \(error.localizedDescription)"
        }
    }

    private func exportConfig() {
        guard let url = Panels.save("Voltie Settings.json", type: .json) else { return }
        do {
            try store.exportConfig(to: url)
        } catch {
            self.error = "Couldn't export settings: \(error.localizedDescription)"
        }
    }
}

private struct DisplaysSection: View {
    @EnvironmentObject private var store: ConfigStore

    var body: some View {
        Section("Displays") {
            Picker("Show On", selection: $store.config.displays.mode) {
                ForEach(DisplayMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            if store.config.displays.mode == .selected {
                ForEach(NSScreen.screens, id: \.uuid) { screen in
                    Toggle(screen.localizedName, isOn: Binding(
                        get: { store.config.displays.selected.contains(screen.uuid) },
                        set: { on in
                            store.config.displays.selected.removeAll { $0 == screen.uuid }
                            if on { store.config.displays.selected.append(screen.uuid) }
                        }
                    ))
                }
            }
        }
    }
}

private struct QuietSection: View {
    @EnvironmentObject private var store: ConfigStore

    var body: some View {
        let quiet = $store.config.quiet
        Section {
            Toggle("While a full-screen app is in front", isOn: quiet.fullScreen)
            Toggle("While sharing or recording the screen", isOn: quiet.screenSharing)
            Toggle("While on a call (microphone or camera in use)", isOn: quiet.calls)
            Toggle("On a schedule", isOn: quiet.scheduled)
            if store.config.quiet.scheduled {
                DatePicker("From", selection: time(quiet.start), displayedComponents: .hourAndMinute)
                DatePicker("Until", selection: time(quiet.end), displayedComponents: .hourAndMinute)
            }
            HStack {
                Spacer()
                Button("Reset Quiet Mode") { store.config.quiet = .defaults }
            }
        } header: {
            Text("Quiet Mode")
        } footer: {
            Text("Animations and sounds are skipped while any enabled rule applies. Previews always play.")
                .foregroundStyle(.secondary)
        }
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(minutes.wrappedValue) * 60) },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }
}
