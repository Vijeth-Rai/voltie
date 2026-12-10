import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    var body: some View {
        TabView {
            EventsPane().tabItem { Label("Events", systemImage: "bolt") }
            StylesPane().tabItem { Label("Animations", systemImage: "sparkles") }
            ThemesPane().tabItem { Label("Themes", systemImage: "paintpalette") }
            TextPane().tabItem { Label("Text", systemImage: "textformat") }
            SoundsPane().tabItem { Label("Sounds", systemImage: "speaker.wave.2") }
            GeneralPane().tabItem { Label("General", systemImage: "gearshape") }
        }
        .padding(12)
        .frame(minWidth: 720, minHeight: 540)
    }
}

struct PaneFooter<Leading: View>: View {
    let resetTitle: String
    let reset: () -> Void
    @ViewBuilder var leading: Leading

    var body: some View {
        HStack {
            leading
            Spacer()
            Button(resetTitle, role: .destructive, action: reset)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }
}

extension PaneFooter where Leading == EmptyView {
    init(resetTitle: String = "Reset to Defaults", reset: @escaping () -> Void) {
        self.init(resetTitle: resetTitle, reset: reset) { EmptyView() }
    }
}

struct ValueSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 0.05
    var format: (Double) -> String = { String(format: "%.2f", $0) }

    var body: some View {
        LabeledContent(title) {
            HStack {
                Slider(value: $value, in: range, step: step)
                Text(format(value))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 56, alignment: .trailing)
            }
        }
    }
}

extension Binding where Value == RGBA {
    var color: Binding<Color> {
        Binding<Color>(
            get: { Color(nsColor: wrappedValue.nsColor) },
            set: { wrappedValue = RGBA(NSColor($0)) }
        )
    }
}

enum Panels {
    @MainActor
    static func open(_ types: [UTType]) -> URL? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = types
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    @MainActor
    static func save(_ name: String, type: UTType) -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = name
        return panel.runModal() == .OK ? panel.url : nil
    }
}
