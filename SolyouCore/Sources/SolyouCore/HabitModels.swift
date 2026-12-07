import Foundation

#if canImport(SwiftData)
import SwiftData

@Model
public final class Habit {
    public var id: UUID = UUID()
    public var name: String = ""
    public var emoji: String = "✨"
    public var kindRaw: String = HabitKind.build.rawValue
    public var whyText: String = ""
    public var goalDays: Int = 30
    public var createdAt: Date = Date()
    public var reminderEnabled: Bool = true
    public var reminderHour: Int = 9
    public var reminderMinute: Int = 0
    public var sortIndex: Int = 0
    public var celebratedRaw: String = ""

    @Relationship(deleteRule: .cascade, inverse: \DayRecord.habit)
    public var records: [DayRecord] = []

    public init(
        id: UUID = UUID(),
        name: String,
        emoji: String,
        kind: HabitKind,
        whyText: String,
        goalDays: Int,
        createdAt: Date = .now,
        reminderEnabled: Bool = true,
        reminderHour: Int = 9,
        reminderMinute: Int = 0,
        sortIndex: Int = 0
    ) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.kindRaw = kind.rawValue
        self.whyText = whyText
        self.goalDays = goalDays
        self.createdAt = createdAt
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.sortIndex = sortIndex
        self.celebratedRaw = ""
        self.records = []
    }

    public var kind: HabitKind {
        get { HabitKind(rawValue: kindRaw) ?? .build }
        set { kindRaw = newValue.rawValue }
    }

    public var celebratedMilestones: Set<Int> {
        get { Set(celebratedRaw.split(separator: ",").compactMap { Int($0) }) }
        set { celebratedRaw = newValue.sorted().map(String.init).joined(separator: ",") }
    }

    public func logs() -> [HabitLog] {
        records.compactMap { record in
            guard let day = DayStamp(key: record.dayKey), let mark = LogMark(rawValue: record.markRaw) else {
                return nil
            }
            return HabitLog(day: day, mark: mark)
        }
    }

    public func evaluation(today: DayStamp, calendar: Calendar = .current) -> StreakEvaluation {
        StreakEngine.evaluate(
            kind: kind,
            start: DayStamp.from(createdAt, calendar: calendar),
            today: today,
            goalDays: goalDays,
            logs: logs(),
            celebrated: celebratedMilestones,
            calendar: calendar
        )
    }
}

@Model
public final class DayRecord {
    public var dayKey: String = ""
    public var markRaw: String = LogMark.completed.rawValue
    public var habit: Habit?

    public init(dayKey: String, mark: LogMark, habit: Habit? = nil) {
        self.dayKey = dayKey
        self.markRaw = mark.rawValue
        self.habit = habit
    }

    public var mark: LogMark {
        get { LogMark(rawValue: markRaw) ?? .completed }
        set { markRaw = newValue.rawValue }
    }
}

@Model
public final class AppSettings {
    public var singletonKey: String = "settings"
    public var eveningNudgeEnabled: Bool = true
    public var eveningNudgeHour: Int = 20
    public var eveningNudgeMinute: Int = 30

    public init() {
        self.singletonKey = "settings"
        self.eveningNudgeEnabled = true
        self.eveningNudgeHour = 20
        self.eveningNudgeMinute = 30
    }
}

public enum HabitStoreError: Error {
    case unavailable
}

@MainActor
public enum HabitEditing {
    public static func setMark(_ mark: LogMark, on habit: Habit, day: DayStamp, context: ModelContext) throws {
        if let existing = habit.records.first(where: { $0.dayKey == day.key }) {
            existing.markRaw = mark.rawValue
        } else {
            let record = DayRecord(dayKey: day.key, mark: mark, habit: habit)
            context.insert(record)
            habit.records.append(record)
        }
        try context.save()
    }

    public static func clearMark(on habit: Habit, day: DayStamp, context: ModelContext) throws {
        let matches = habit.records.filter { $0.dayKey == day.key }
        for record in matches {
            context.delete(record)
        }
        try context.save()
    }

    public static func markCelebrated(_ habit: Habit, today: DayStamp, calendar: Calendar = .current, context: ModelContext) throws {
        let evaluation = habit.evaluation(today: today, calendar: calendar)
        var celebrated = habit.celebratedMilestones
        for day in evaluation.uncelebratedMilestones where day <= evaluation.currentStreak {
            celebrated.insert(day)
        }
        habit.celebratedMilestones = celebrated
        try context.save()
    }

    public static func clearCelebrationsIfBroken(_ habit: Habit, today: DayStamp, calendar: Calendar = .current) {
        let evaluation = habit.evaluation(today: today, calendar: calendar)
        if evaluation.currentStreak == 0, !habit.celebratedMilestones.isEmpty {
            habit.celebratedRaw = ""
        }
    }
}

public enum SharedStore {
    public static let storeName = "Solyou"

    public static func appGroupAvailable() -> Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Brand.appGroupID) != nil
    }

    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Habit.self, DayRecord.self, AppSettings.self])
        if inMemory {
            let configuration = ModelConfiguration(
                "Memory",
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
            return try ModelContainer(for: schema, configurations: configuration)
        }
        if appGroupAvailable() {
            let configuration = ModelConfiguration(
                storeName,
                schema: schema,
                groupContainer: .identifier(Brand.appGroupID),
                cloudKitDatabase: .none
            )
            if let container = try? ModelContainer(for: schema, configurations: configuration) {
                return container
            }
        }
        let configuration = ModelConfiguration(
            storeName,
            schema: schema,
            isStoredInMemoryOnly: false,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: configuration)
    }

    public static let shared: ModelContainer = {
        if let container = try? makeContainer() {
            return container
        }
        if let container = try? makeContainer(inMemory: true) {
            return container
        }
        fatalError("Solyou could not open a store on this device.")
    }()

    @MainActor
    public static func widgetSnapshot(now: Date = .now, calendar: Calendar = .current) -> WidgetSnapshot {
        let today = DayStamp.from(now, calendar: calendar)
        guard appGroupAvailable() else {
            return WidgetSnapshot(
                lines: [],
                sun: StreakEngine.sunPresence(habits: [], today: today, calendar: calendar),
                groupReady: false
            )
        }
        let context = shared.mainContext
        let descriptor = FetchDescriptor<Habit>(sortBy: [SortDescriptor(\Habit.sortIndex)])
        let habits = (try? context.fetch(descriptor)) ?? []
        let lines = habits.map { habit in
            WidgetSnapshotBuilder.line(
                id: habit.id,
                name: habit.name,
                emoji: habit.emoji,
                kind: habit.kind,
                evaluation: habit.evaluation(today: today, calendar: calendar)
            )
        }
        let sun = StreakEngine.sunPresence(
            habits: habits.map { habit in
                HabitSunInput(
                    kind: habit.kind,
                    start: DayStamp.from(habit.createdAt, calendar: calendar),
                    logs: habit.logs()
                )
            },
            today: today,
            calendar: calendar
        )
        return WidgetSnapshot(lines: lines, sun: sun, groupReady: true)
    }
}
#endif
