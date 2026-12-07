import Foundation

public struct WidgetHabitLine: Identifiable, Sendable, Equatable {
    public var id: UUID
    public var name: String
    public var emoji: String
    public var kind: HabitKind
    public var streak: Int
    public var settled: Bool

    public init(id: UUID, name: String, emoji: String, kind: HabitKind, streak: Int, settled: Bool) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.kind = kind
        self.streak = streak
        self.settled = settled
    }
}

public struct WidgetSnapshot: Sendable, Equatable {
    public var lines: [WidgetHabitLine]
    public var sun: SunPresence
    public var groupReady: Bool

    public init(lines: [WidgetHabitLine], sun: SunPresence, groupReady: Bool) {
        self.lines = lines
        self.sun = sun
        self.groupReady = groupReady
    }
}

public enum WidgetSnapshotBuilder {
    public static func line(
        id: UUID,
        name: String,
        emoji: String,
        kind: HabitKind,
        evaluation: StreakEvaluation
    ) -> WidgetHabitLine {
        let settled: Bool
        switch kind {
        case .build:
            settled = evaluation.today == .completed
        case .quit:
            settled = evaluation.today == .clean
        }
        return WidgetHabitLine(
            id: id,
            name: name,
            emoji: emoji,
            kind: kind,
            streak: evaluation.currentStreak,
            settled: settled
        )
    }

    public static func openBuildCount(_ lines: [WidgetHabitLine]) -> Int {
        lines.filter { $0.kind == .build && !$0.settled }.count
    }
}
