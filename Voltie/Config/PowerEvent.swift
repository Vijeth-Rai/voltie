enum PowerEvent: String, Codable, CaseIterable, Identifiable, CodingKeyRepresentable {
    case pluggedIn
    case unplugged
    case lowBattery
    case chargeLimit

    var id: Self { self }

    var title: String {
        switch self {
        case .pluggedIn: "Plugged In"
        case .unplugged: "Unplugged"
        case .lowBattery: "Low Battery"
        case .chargeLimit: "Charge Limit Reached"
        }
    }

    var symbol: String {
        switch self {
        case .pluggedIn: "bolt.fill"
        case .unplugged: "bolt.slash.fill"
        case .lowBattery: "battery.25"
        case .chargeLimit: "checkmark.seal.fill"
        }
    }

    var isCharging: Bool {
        self == .pluggedIn || self == .chargeLimit
    }
}
