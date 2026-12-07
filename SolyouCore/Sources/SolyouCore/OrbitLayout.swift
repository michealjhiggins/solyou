import Foundation

public struct OrbitSlot: Sendable, Equatable {
    public var ring: Int
    public var index: Int
    public var countInRing: Int
    public var clockwise: Bool
    public var period: Double
    public var phase: Double

    public init(ring: Int, index: Int, countInRing: Int, clockwise: Bool, period: Double, phase: Double) {
        self.ring = ring
        self.index = index
        self.countInRing = countInRing
        self.clockwise = clockwise
        self.period = period
        self.phase = phase
    }
}

public enum OrbitLayout {
    /// Inner rings stay small. Five planets share the first ring; later rings grow.
    public static func rings(for count: Int) -> [Int] {
        if count <= 0 { return [] }
        if count <= 5 { return [count] }
        var remaining = count
        var capacity = 5
        var result: [Int] = []
        while remaining > 0 {
            let take = min(capacity, remaining)
            result.append(take)
            remaining -= take
            capacity += 3
        }
        return result
    }

    public static func slots(for count: Int) -> [OrbitSlot] {
        var slots: [OrbitSlot] = []
        for (ring, size) in rings(for: count).enumerated() {
            for index in 0..<size {
                slots.append(
                    OrbitSlot(
                        ring: ring,
                        index: index,
                        countInRing: size,
                        clockwise: ring.isMultiple(of: 2),
                        period: 240 + Double(ring) * 90,
                        phase: Double(ring) * 0.65
                    )
                )
            }
        }
        return slots
    }

    public static func angle(slot: OrbitSlot, time: TimeInterval) -> Double {
        let direction = slot.clockwise ? 1.0 : -1.0
        let travel = (time / slot.period) * 2 * Double.pi * direction
        let spread = 2 * Double.pi * Double(slot.index) / Double(max(slot.countInRing, 1))
        return slot.phase + spread + travel
    }
}
