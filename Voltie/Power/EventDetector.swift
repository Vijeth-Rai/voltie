struct EventDetector {
    private var previous: PowerSnapshot?
    private var thresholds: Thresholds?
    private var lowArmed = false
    private var limitArmed = false

    mutating func process(_ snapshot: PowerSnapshot, thresholds current: Thresholds) -> [PowerEvent] {
        defer { previous = snapshot }
        if thresholds != current {
            thresholds = current
            lowArmed = snapshot.level > current.low
            limitArmed = snapshot.level < current.limit
        }
        guard let last = previous else { return [] }

        var events: [PowerEvent] = []
        if snapshot.onAC != last.onAC {
            events.append(snapshot.onAC ? .pluggedIn : .unplugged)
        }
        guard snapshot.hasBattery else { return events }

        if lowArmed, !snapshot.onAC, snapshot.level <= current.low {
            events.append(.lowBattery)
            lowArmed = false
        } else if snapshot.level > current.low {
            lowArmed = true
        }

        let pluggedInAtLimit = snapshot.onAC && !last.onAC && snapshot.level >= current.limit
        if (limitArmed || pluggedInAtLimit), snapshot.onAC, snapshot.level >= current.limit {
            events.append(.chargeLimit)
            limitArmed = false
        } else if snapshot.level < current.limit {
            limitArmed = true
        }
        return events
    }
}
