import SwiftUI

struct TextPane: View {
    @EnvironmentObject private var store: ConfigStore
    @Environment(\.appActions) private var actions
    @State private var families: [String] = []

    var body: some View {
        let text = $store.config.text
        VStack(spacing: 0) {
            Form {
                Section("Content") {
                    Toggle("Show Percentage", isOn: text.showPercent)
                    Toggle("Show Event Label", isOn: text.showLabel)
                }
                Section("Typography") {
                    Picker("Font", selection: text.font) {
                        Text("System").tag("")
                        Divider()
                        ForEach(families, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Weight", selection: text.weight) {
                        ForEach(FontWeight.allCases) { Text($0.title).tag($0) }
                    }
                    ValueSlider(title: "Size", value: text.size, range: 10...56, step: 1) { "\(Int($0))pt" }
                    ColorPicker("Color", selection: text.color.color, supportsOpacity: true)
                    Text("\(PowerMonitor.current().level)%  Charging")
                        .font(Font(store.config.text.font(size: CGFloat(store.config.text.size))))
                        .foregroundStyle(Color(nsColor: store.config.text.color.nsColor))
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: store.config.theme(nil).background.nsColor)))
                }
                Section {
                    HStack {
                        Spacer()
                        Button {
                            actions.preview(.pluggedIn)
                        } label: {
                            Label("Preview", systemImage: "play.fill")
                        }
                    }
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
