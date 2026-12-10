import SwiftUI

struct TextPane: View {
    @EnvironmentObject private var store: ConfigStore
    @State private var families: [String] = []
    @State private var event: PowerEvent = .pluggedIn

    var body: some View {
        let text = $store.config.text
        VStack(spacing: 0) {
            PreviewStage(style: nil, theme: nil, event: $event)
            Form {
                Section("Content") {
                    Toggle("Show Percentage", isOn: text.showPercent)
                    Toggle("Show Event Label", isOn: text.showLabel)
                }
                Section("Typography") {
                    Picker("Font", selection: text.font) {
                        ForEach(TextConfig.systemFonts, id: \.0) { Text($0.1).tag($0.0) }
                        Divider()
                        ForEach(families, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Weight", selection: text.weight) {
                        ForEach(FontWeight.allCases) { Text($0.title).tag($0) }
                    }
                    ValueSlider(title: "Size", value: text.size, range: 10...56, step: 1) { "\(Int($0))pt" }
                    ColorPicker("Color", selection: text.color.color, supportsOpacity: true)
                }
            }
            .formStyle(.grouped)
            PaneFooter {
                store.config.text = .defaults
            }
        }
        .onAppear {
            if families.isEmpty {
                families = NSFontManager.shared.availableFontFamilies.sorted()
            }
        }
    }
}
