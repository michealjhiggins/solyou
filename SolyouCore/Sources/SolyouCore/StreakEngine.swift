import Foundation

public enum ResolvedDay: String, Sendable, Equatable {
    case pending
    case completed
    case clean
    case frozen
    case protectedSlip
    case slip
    case missed
}

public struct StreakEvaluation: Sendable, Equatable {
    public var currentStreak: Int
    public var bestStreak: Int
    public var freezesHeld: Int
    public var goalDays: Int
    public var goalProgress: Double
    public var goalReached: Bool
    public var today: ResolvedDay
    public var days: [DayStamp: ResolvedDay]
    public var earnedMilestones: [Int]
    public var uncelebratedMilestones: [Int]
    public var planetLevel: PlanetLevel

    public var headlineMilestone: Int? {
        uncelebratedMilestones.max()
    }

    public init(
        currentStreak: Int,
        bestStreak: Int,
        freezesHeld: Int,
        goalDays: Int,
        goalProgress: Double,
        goalReached: Bool,
        today: ResolvedDay,
        days: [DayStamp: ResolvedDay],
        earnedMilestones: [Int],
        uncelebratedMilestones: [Int],
        planetLevel: PlanetLevel
    ) {
        self.currentStreak = currentStreak
        self.bestStreak = bestStreak
        self.freezesHeld = freezesHeld
        self.goalDays = goalDays
        self.goalProgress = goalProgress
        self.goalReached = goalReached
        self.today = today
        self.days = days
        self.earnedMilestones = earnedMilestones
        self.uncelebratedMilestones = uncelebratedMilestones
        self.planetLevel = planetLevel
    }
}

public struct SunPresence: Sendable, Equatable {
    public var score: Double
    public var scale: Double
    public var glow: Double
    public var line: String

    public init(score: Double, scale: Double, glow: Double, line: String) {
        self.score = score
        self.scale = scale
        self.glow = glow
        self.line = line
    }
}

public struct HabitSunInput: Sendable {
    public var kind: HabitKind
    public var start: DayStamp
    public var logs: [HabitLog]

    public init(kind: HabitKind, start: DayStamp, logs: [HabitLog]) {
        self.kind = kind
        self.start = start
        self.logs = logs
    }
}

/// Replays a habit from its start day through today.
///
/// Build habits count a day only when it was marked complete. A closed day with
/// no mark is a miss. Quit habits count every unmarked day as clean.
/// Today stays pending for a build habit until it is marked, so an open day
/// never breaks a streak. A quit habit counts today as clean until a slip is logged.
///
/// A freeze is earned each time the current streak reaches another 7 days, up to
/// 2 held. Awards past the cap are not banked. A miss, or a quit slip, spends one
/// freeze and leaves the streak where it is. With none left, the streak returns
/// to zero. A slip stays on the record even when a freeze protects the streak.
public enum StreakEngine {
    public static let milestones = [3, 7, 14, 30, 50, 100]
    public static let maxFreezes = 2
    public static let daysPerFreeze = 7

    public static func evaluate(
        kind: HabitKind,
        start: DayStamp,
        today: DayStamp,
        goalDays: Int,
        logs: [HabitLog],
        celebrated: Set<Int>,
        calendar: Calendar
    ) -> StreakEvaluation {
        let safeGoal = max(1, goalDays)
        guard today >= start else {
            return StreakEvaluation(
                currentStreak: 0,
                bestStreak: 0,
                freezesHeld: 0,
                goalDays: safeGoal,
                goalProgress: 0,
                goalReached: false,
                today: .pending,
                days: [:],
                earnedMilestones: [],
                uncelebratedMilestones: [],
                planetLevel: .dormant
            )
        }

        var marks: [DayStamp: LogMark] = [:]
        for log in logs where log.day >= start && log.day <= today {
            marks[log.day] = log.mark
        }

        var state = Run()
        var resolved: [DayStamp: ResolvedDay] = [:]
        var earned = Set<Int>()

        let closedEnd = today.adding(days: -1, calendar: calendar)
        if closedEnd >= start {
            for day in start.days(through: closedEnd, calendar: calendar) {
                let visual = state.apply(kind: kind, mark: marks[day], closesDay: true)
                resolved[day] = visual
                noteMilestones(streak: state.streak, into: &earned)
            }
        }

        let todayVisual = state.apply(kind: kind, mark: marks[today], closesDay: false)
        resolved[today] = todayVisual
        noteMilestones(streak: state.streak, into: &earned)

        let earnedSorted = milestones.filter { earned.contains($0) }
        let uncelebrated = earnedSorted.filter { $0 <= state.streak && !celebrated.contains($0) }
        let progress = min(1, Double(state.streak) / Double(safeGoal))

        return StreakEvaluation(
            currentStreak: state.streak,
            bestStreak: state.best,
            freezesHeld: state.held,
            goalDays: safeGoal,
            goalProgress: progress,
            goalReached: state.best >= safeGoal,
            today: todayVisual,
            days: resolved,
            earnedMilestones: earnedSorted,
            uncelebratedMilestones: uncelebrated,
            planetLevel: PlanetLevel.forStreak(state.streak)
        )
    }

    public static func sunPresence(
        habits: [HabitSunInput],
        today: DayStamp,
        calendar: Calendar,
        window: Int = 14
    ) -> SunPresence {
        var good = 0
        var total = 0
        let windowStart = today.adding(days: -(max(window, 1) - 1), calendar: calendar)
        for habit in habits {
            let evaluation = evaluate(
                kind: habit.kind,
                start: habit.start,
                today: today,
                goalDays: 1,
                logs: habit.logs,
                celebrated: [],
                calendar: calendar
            )
            for day in windowStart.days(through: today, calendar: calendar) {
                guard let status = evaluation.days[day] else { continue }
                switch status {
                case .completed, .clean, .frozen:
                    good += 1
                    total += 1
                case .protectedSlip, .slip, .missed:
                    total += 1
                case .pending:
                    break
                }
            }
        }
        let score = total == 0 ? 0.72 : Double(good) / Double(total)
        return SunPresence(
            score: score,
            scale: 0.88 + 0.30 * score,
            glow: 0.25 + 0.75 * score,
            line: SunCopy.line(score: score)
        )
    }

    private static func noteMilestones(streak: Int, into earned: inout Set<Int>) {
        for milestone in milestones where streak >= milestone {
            earned.insert(milestone)
        }
    }

    private struct Run {
        var streak = 0
        var best = 0
        var held = 0
        var nextAward = StreakEngine.daysPerFreeze

        mutating func apply(kind: HabitKind, mark: LogMark?, closesDay: Bool) -> ResolvedDay {
            switch kind {
            case .build:
                if mark == .completed {
                    return succeed(as: .completed)
                }
                if closesDay {
                    return fail(slip: false)
                }
                return .pending
            case .quit:
                if mark == .slip {
                    return fail(slip: true)
                }
                return succeed(as: .clean)
            }
        }

        private mutating func succeed(as visual: ResolvedDay) -> ResolvedDay {
            streak += 1
            if streak >= nextAward {
                if held < StreakEngine.maxFreezes {
                    held += 1
                }
                nextAward += StreakEngine.daysPerFreeze
            }
            best = max(best, streak)
            return visual
        }

        private mutating func fail(slip: Bool) -> ResolvedDay {
            if held > 0 {
                held -= 1
                best = max(best, streak)
                return slip ? .protectedSlip : .frozen
            }
            streak = 0
            nextAward = StreakEngine.daysPerFreeze
            return slip ? .slip : .missed
        }
    }
}
