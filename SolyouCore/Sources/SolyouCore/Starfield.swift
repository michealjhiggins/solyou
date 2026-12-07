import Foundation

public struct StarSpec: Sendable, Equatable {
    public var x: Double
    public var y: Double
    public var size: Double
    public var alpha: Double
    public var speed: Double
}

public enum StarfieldModel {
    public static let stars: [StarSpec] = makeStars(count: 90, seed: 0x5017_0001)

    public static func makeStars(count: Int, seed: UInt64) -> [StarSpec] {
        var rng = SplitMix64(state: seed)
        return (0..<count).map { _ in
            StarSpec(
                x: rng.nextUnit(),
                y: rng.nextUnit(),
                size: 0.5 + rng.nextUnit() * 1.35,
                alpha: 0.12 + rng.nextUnit() * 0.5,
                speed: 0.0012 + rng.nextUnit() * 0.0035
            )
        }
    }

    public static func wrappedX(star: StarSpec, time: TimeInterval) -> Double {
        var x = (star.x + time * star.speed).truncatingRemainder(dividingBy: 1)
        if x < 0 { x += 1 }
        return x
    }
}

struct SplitMix64 {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextUnit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct StarfieldView: View {
    private var animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(animated: Bool = true) {
        self.animated = animated
    }

    public var body: some View {
        let motion = animated && !reduceMotion
        Group {
            if motion {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                    field(time: timeline.date.timeIntervalSinceReferenceDate)
                }
            } else {
                field(time: 0)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func field(time: TimeInterval) -> some View {
        Canvas { context, size in
            for star in StarfieldModel.stars {
                let x = StarfieldModel.wrappedX(star: star, time: time) * size.width
                let y = star.y * size.height
                let rect = CGRect(x: x, y: y, width: star.size, height: star.size)
                context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(star.alpha)))
            }
        }
    }
}
#endif
