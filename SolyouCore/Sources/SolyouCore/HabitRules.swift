import Foundation

public enum HabitRules {
    public static let maxNameLength = 40
    public static let maxWhyLength = 120
    public static let minGoal = 1
    public static let maxGoal = 999
    public static let goalPresets = [7, 30, 66, 100]
    public static let buildEmoji = "✨"
    public static let quitEmoji = "🍃"

    public static func normalizedName(_ raw: String) -> String {
        String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNameLength))
    }

    public static func isValidName(_ raw: String) -> Bool {
        !normalizedName(raw).isEmpty
    }

    public static func normalizedWhy(_ raw: String) -> String {
        String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxWhyLength))
    }

    /// The first extended grapheme cluster, or the build default when empty.
    public static func normalizedEmoji(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return buildEmoji }
        return String(first)
    }

    public static func goal(_ days: Int) -> Int {
        min(maxGoal, max(minGoal, days))
    }
}
