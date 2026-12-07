import Foundation

public enum HabitSummary {
    public static func streakText(kind: HabitKind, days: Int) -> String {
        switch kind {
        case .build:
            return days == 1 ? "1 day streak" : "\(days) day streak"
        case .quit:
            return days == 1 ? "1 day clean" : "\(days) days clean"
        }
    }

    public static func bestText(days: Int) -> String {
        days == 1 ? "Best 1 day" : "Best \(days) days"
    }

    public static func freezeText(held: Int) -> String {
        let cap = StreakEngine.maxFreezes
        let every = StreakEngine.daysPerFreeze
        if held <= 0 {
            return "No freeze held. \(every) days in a row earns one, up to \(cap)."
        }
        if held == 1 {
            return "1 freeze held. It keeps one missed day from ending the streak."
        }
        return "\(held) freezes held. Each one keeps a missed day from ending the streak."
    }

    public static func goalCaption(current: Int, goal: Int, reached: Bool) -> String {
        if reached && current < goal {
            return "Goal already reached. This run is \(current) of \(goal)."
        }
        return "\(current) of \(goal) days"
    }
}

public enum ReminderCopy {
    public static func habitBody(kind: HabitKind, why: String) -> String {
        let reason = why.trimmingCharacters(in: .whitespacesAndNewlines)
        if !reason.isEmpty { return reason }
        switch kind {
        case .build:
            return "A quiet moment to keep this one."
        case .quit:
            return "Another clean day is yours to keep."
        }
    }

    public static func nudgeTitle() -> String {
        "Before the day closes"
    }

    /// Generic on purpose: a repeating reminder cannot know what is still open.
    public static func nudgeBody() -> String {
        "If a habit is still open, one tap keeps the streak."
    }
}

public enum SunCopy {
    public static func line(score: Double) -> String {
        switch score {
        case 0.85...: return "The sun is bright"
        case 0.6..<0.85: return "The sun is steady"
        default: return "The sun is quiet"
        }
    }
}
