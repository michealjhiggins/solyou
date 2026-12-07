import Foundation

public enum HabitKind: String, Sendable, Codable, CaseIterable {
    /// Tap once on a day you kept the habit.
    case build
    /// Days count as clean on their own. Tap only to record a slip.
    case quit
}

public enum LogMark: String, Sendable, Codable {
    case completed
    case slip
}

public struct HabitLog: Hashable, Sendable {
    public var day: DayStamp
    public var mark: LogMark

    public init(day: DayStamp, mark: LogMark) {
        self.day = day
        self.mark = mark
    }
}

public enum PlanetLevel: Int, Sendable, Comparable, CaseIterable {
    case dormant = 0
    case spark = 3
    case kindling = 7
    case orbit = 14
    case blaze = 30
    case corona = 50
    case star = 100

    public static func forStreak(_ streak: Int) -> PlanetLevel {
        switch streak {
        case 100...: return .star
        case 50..<100: return .corona
        case 30..<50: return .blaze
        case 14..<30: return .orbit
        case 7..<14: return .kindling
        case 3..<7: return .spark
        default: return .dormant
        }
    }

    /// Diameter relative to a settled planet.
    public var relativeSize: Double {
        switch self {
        case .dormant: return 0.78
        case .spark: return 0.86
        case .kindling: return 0.94
        case .orbit: return 1.02
        case .blaze: return 1.12
        case .corona: return 1.24
        case .star: return 1.36
        }
    }

    public var brightness: Double {
        switch self {
        case .dormant: return 0.48
        case .spark: return 0.62
        case .kindling: return 0.74
        case .orbit: return 0.84
        case .blaze: return 0.92
        case .corona: return 0.97
        case .star: return 1
        }
    }

    public var glow: Double {
        switch self {
        case .dormant: return 0.16
        case .spark: return 0.30
        case .kindling: return 0.42
        case .orbit: return 0.56
        case .blaze: return 0.72
        case .corona: return 0.86
        case .star: return 1
        }
    }

    public static func < (lhs: PlanetLevel, rhs: PlanetLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
