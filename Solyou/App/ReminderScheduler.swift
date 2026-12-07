import Foundation
import SolyouCore
import UserNotifications
import WidgetKit

@MainActor
enum ReminderScheduler {
    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    static func reschedule(habits: [Habit], settings: AppSettings?) async {
        WidgetCenter.shared.reloadAllTimelines()
        let center = UNUserNotificationCenter.current()
        let authorization = await center.notificationSettings().authorizationStatus
        guard authorization == .authorized || authorization == .provisional || authorization == .ephemeral else {
            return
        }

        let reminders: [(id: UUID, name: String, why: String, kind: HabitKind, hour: Int, minute: Int)] = habits.compactMap { habit in
            guard habit.reminderEnabled else { return nil }
            return (habit.id, habit.name, habit.whyText, habit.kind, habit.reminderHour, habit.reminderMinute)
        }
        let nudge = settings.map { item in
            (enabled: item.eveningNudgeEnabled, hour: item.eveningNudgeHour, minute: item.eveningNudgeMinute)
        }
        let hasBuildHabit = habits.contains { $0.kind == .build }

        center.removeAllPendingNotificationRequests()

        for habit in reminders.prefix(60) {
            let content = UNMutableNotificationContent()
            content.title = habit.name
            content.body = ReminderCopy.habitBody(kind: habit.kind, why: habit.why)
            content.sound = .default
            content.userInfo = ["habitID": habit.id.uuidString]
            var components = DateComponents()
            components.hour = habit.hour
            components.minute = habit.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(identifier: "habit-\(habit.id.uuidString)", content: content, trigger: trigger)
            try? await center.add(request)
        }

        if let nudge, nudge.enabled, hasBuildHabit {
            let content = UNMutableNotificationContent()
            content.title = ReminderCopy.nudgeTitle()
            content.body = ReminderCopy.nudgeBody()
            content.sound = .default
            var components = DateComponents()
            components.hour = nudge.hour
            components.minute = nudge.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(identifier: "evening-nudge", content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
