import Foundation
import SolyouCore

enum Clock {
    static var now: Date {
        #if DEBUG
        if let raw = ProcessInfo.processInfo.environment["SOLYOU_NOW"] {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: raw) {
                return date
            }
        }
        #endif
        return .now
    }

    static var today: DayStamp {
        DayStamp.from(now, calendar: .current)
    }

    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-ui-testing")
    }

    static var shouldResetStore: Bool {
        ProcessInfo.processInfo.arguments.contains("-reset-store")
    }
}
