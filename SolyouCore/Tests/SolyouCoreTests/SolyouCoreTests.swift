import XCTest
@testable import SolyouCore

final class SolyouCoreTests: XCTestCase {
    private let calendar = TestCalendar.utc

    func testBuildCountsOnlyCompletedDays() {
        let result = evaluate(start: 1, today: 1, completed: [1])
        XCTAssertEqual(result.currentStreak, 1)
        XCTAssertEqual(result.today, .completed)
        XCTAssertEqual(result.freezesHeld, 0)
        XCTAssertEqual(result.planetLevel, .dormant)
    }

    func testOpenDayDoesNotBreakAStreak() {
        let result = evaluate(start: 1, today: 6, completed: [1, 2, 3, 4, 5])
        XCTAssertEqual(result.currentStreak, 5)
        XCTAssertEqual(result.today, .pending)
        XCTAssertEqual(result.bestStreak, 5)
    }

    func testMissWithoutAFreezeBreaksTheStreak() {
        let result = evaluate(start: 1, today: 5, completed: [1, 2, 3])
        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.bestStreak, 3)
        XCTAssertEqual(result.days[day(4)], .missed)
        XCTAssertEqual(result.earnedMilestones, [3])
        XCTAssertEqual(result.uncelebratedMilestones, [])
        XCTAssertEqual(result.today, .pending)
    }

    func testSevenDaysEarnsOneFreeze() {
        let result = evaluate(start: 1, today: 7, completed: Array(1...7))
        XCTAssertEqual(result.currentStreak, 7)
        XCTAssertEqual(result.freezesHeld, 1)
        XCTAssertEqual(result.planetLevel, .kindling)
        XCTAssertTrue(result.earnedMilestones.contains(7))
    }

    func testFreezeSavesOneMissedDay() {
        let result = evaluate(start: 1, today: 9, completed: Array(1...7))
        XCTAssertEqual(result.days[day(8)], .frozen)
        XCTAssertEqual(result.currentStreak, 7)
        XCTAssertEqual(result.freezesHeld, 0)
        XCTAssertEqual(result.bestStreak, 7)
        XCTAssertEqual(result.today, .pending)
    }

    func testSecondMissBreaksAfterTheFreezeIsSpent() {
        let result = evaluate(start: 1, today: 10, completed: Array(1...7))
        XCTAssertEqual(result.days[day(8)], .frozen)
        XCTAssertEqual(result.days[day(9)], .missed)
        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.bestStreak, 7)
    }

    func testFreezesCapAtTwoAndDoNotBank() {
        let result = evaluate(start: 1, today: 21, completed: Array(1...21))
        XCTAssertEqual(result.currentStreak, 21)
        XCTAssertEqual(result.freezesHeld, 2)
        XCTAssertEqual(result.earnedMilestones, [3, 7, 14])
    }

    func testSpentFreezeIsEarnedAgainOnlyAtTheNextThreshold() {
        var completed = Array(1...29)
        completed.removeAll { $0 == 22 }
        let result = evaluate(start: 1, today: 29, completed: completed)
        XCTAssertEqual(result.days[day(22)], .frozen)
        XCTAssertEqual(result.currentStreak, 28)
        XCTAssertEqual(result.freezesHeld, 2)
    }

    func testQuitCountsCleanDaysWithoutATap() {
        let today = evaluate(kind: .quit, start: 1, today: 1)
        XCTAssertEqual(today.currentStreak, 1)
        XCTAssertEqual(today.today, .clean)

        let later = evaluate(kind: .quit, start: 1, today: 5)
        XCTAssertEqual(later.currentStreak, 5)
        XCTAssertEqual(later.freezesHeld, 0)
    }

    func testQuitSlipIsKeptAndBreaksAShortStreak() {
        let result = evaluate(kind: .quit, start: 1, today: 3, slips: [3])
        XCTAssertEqual(result.days[day(1)], .clean)
        XCTAssertEqual(result.today, .slip)
        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.bestStreak, 2)
    }

    func testQuitSlipUsesAFreezeAndStaysOnTheRecord() {
        let result = evaluate(kind: .quit, start: 1, today: 8, slips: [8])
        XCTAssertEqual(result.today, .protectedSlip)
        XCTAssertEqual(result.currentStreak, 7)
        XCTAssertEqual(result.freezesHeld, 0)
        XCTAssertEqual(result.bestStreak, 7)
    }

    func testQuitStreakRebuildsAfterASlip() {
        let result = evaluate(kind: .quit, start: 1, today: 3, slips: [2])
        XCTAssertEqual(result.days[day(2)], .slip)
        XCTAssertEqual(result.today, .clean)
        XCTAssertEqual(result.currentStreak, 1)
        XCTAssertEqual(result.bestStreak, 1)
    }

    func testGoalRingUsesTheCurrentRunAndRemembersAReachedGoal() {
        let midway = evaluate(start: 1, today: 15, completed: Array(1...15), goal: 30)
        XCTAssertEqual(midway.goalProgress, 0.5, accuracy: 0.001)
        XCTAssertFalse(midway.goalReached)

        let result = evaluate(start: 1, today: 34, completed: Array(1...30), goal: 30)
        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.bestStreak, 30)
        XCTAssertTrue(result.goalReached)
        XCTAssertEqual(result.goalProgress, 0, accuracy: 0.001)
        XCTAssertEqual(result.days[day(31)], .frozen)
        XCTAssertEqual(result.days[day(32)], .frozen)
        XCTAssertEqual(result.days[day(33)], .missed)
    }

    func testCelebratedMilestonesAreNotOfferedAgain() {
        let result = evaluate(start: 1, today: 15, completed: Array(1...15), celebrated: [3, 7])
        XCTAssertEqual(result.earnedMilestones, [3, 7, 14])
        XCTAssertEqual(result.uncelebratedMilestones, [14])
        XCTAssertEqual(result.headlineMilestone, 14)
    }

    func testLogsOutsideTheHabitAreIgnored() {
        let result = evaluate(start: 1, today: 2, completed: [0, 1, 2, 99])
        XCTAssertEqual(result.currentStreak, 2)
    }

    func testSunScoreIgnoresPendingDays() {
        let calm = StreakEngine.sunPresence(habits: [], today: day(3), calendar: calendar)
        XCTAssertEqual(calm.score, 0.72, accuracy: 0.001)

        let perfect = StreakEngine.sunPresence(
            habits: [HabitSunInput(kind: .build, start: day(1), logs: [1, 2, 3].map { HabitLog(day: day($0), mark: .completed) })],
            today: day(3),
            calendar: calendar
        )
        XCTAssertEqual(perfect.score, 1, accuracy: 0.001)
        XCTAssertEqual(perfect.line, "The sun is bright")

        let mixed = StreakEngine.sunPresence(
            habits: [HabitSunInput(kind: .build, start: day(1), logs: [HabitLog(day: day(1), mark: .completed)])],
            today: day(3),
            calendar: calendar
        )
        XCTAssertEqual(mixed.score, 0.5, accuracy: 0.001)
        XCTAssertEqual(mixed.line, "The sun is quiet")
    }

    func testPlanetLevelsStepUpAtMilestones() {
        XCTAssertEqual(PlanetLevel.forStreak(0), .dormant)
        XCTAssertEqual(PlanetLevel.forStreak(2), .dormant)
        XCTAssertEqual(PlanetLevel.forStreak(3), .spark)
        XCTAssertEqual(PlanetLevel.forStreak(7), .kindling)
        XCTAssertEqual(PlanetLevel.forStreak(14), .orbit)
        XCTAssertEqual(PlanetLevel.forStreak(30), .blaze)
        XCTAssertEqual(PlanetLevel.forStreak(50), .corona)
        XCTAssertEqual(PlanetLevel.forStreak(100), .star)
        XCTAssertEqual(PlanetLevel.forStreak(140), .star)
        XCTAssertLessThan(PlanetLevel.dormant.relativeSize, PlanetLevel.star.relativeSize)
        XCTAssertLessThan(PlanetLevel.dormant.brightness, PlanetLevel.star.brightness)
    }

    func testOrbitRingsAndMotion() {
        XCTAssertEqual(OrbitLayout.rings(for: 0), [])
        XCTAssertEqual(OrbitLayout.rings(for: 1), [1])
        XCTAssertEqual(OrbitLayout.rings(for: 5), [5])
        XCTAssertEqual(OrbitLayout.rings(for: 6), [5, 1])
        let slots = OrbitLayout.slots(for: 6)
        XCTAssertEqual(slots.count, 6)
        XCTAssertEqual(slots[5].ring, 1)
        let still = OrbitLayout.angle(slot: slots[0], time: 0)
        let later = OrbitLayout.angle(slot: slots[0], time: slots[0].period)
        XCTAssertEqual(cos(still), cos(later), accuracy: 0.0001)
        XCTAssertEqual(sin(still), sin(later), accuracy: 0.0001)
        XCTAssertNotEqual(OrbitLayout.angle(slot: slots[0], time: 20), still)
    }

    func testEntitlementLimitIsOffUntilALaterRelease() {
        XCTAssertTrue(SolyouAccess.current.canAddHabit(activeCount: 100))
        let futureFree = EntitlementPolicy(freeHabitLimit: 3, isPaid: false)
        XCTAssertTrue(futureFree.canAddHabit(activeCount: 2))
        XCTAssertFalse(futureFree.canAddHabit(activeCount: 3))
        XCTAssertTrue(EntitlementPolicy(freeHabitLimit: 3, isPaid: true).canAddHabit(activeCount: 9))
        XCTAssertEqual(futureFree.limitDescription, "Free includes 3 habits.")
    }

    func testHabitRulesTrimAndClamp() {
        XCTAssertEqual(HabitRules.normalizedName("  Read  "), "Read")
        XCTAssertFalse(HabitRules.isValidName("   "))
        XCTAssertEqual(HabitRules.normalizedWhy(String(repeating: "a", count: 200)).count, 120)
        XCTAssertEqual(HabitRules.normalizedEmoji(""), "✨")
        XCTAssertEqual(HabitRules.normalizedEmoji("🍃 extra"), "🍃")
        XCTAssertEqual(HabitRules.goal(0), 1)
        XCTAssertEqual(HabitRules.goal(5000), 999)
        XCTAssertEqual(HabitRules.goalPresets, [7, 30, 66, 100])
    }

    func testCopyUsesTheReasonAndAustralianServices() {
        XCTAssertEqual(ReminderCopy.habitBody(kind: .build, why: "To read before sleep"), "To read before sleep")
        XCTAssertFalse(ReminderCopy.habitBody(kind: .quit, why: "  ").isEmpty)
        XCTAssertTrue(ReminderCopy.nudgeBody().contains("streak"))
        XCTAssertEqual(HabitSummary.streakText(kind: .build, days: 1), "1 day streak")
        XCTAssertEqual(HabitSummary.streakText(kind: .quit, days: 4), "4 days clean")
        XCTAssertTrue(HabitSummary.freezeText(held: 0).contains("7"))
        let names = SupportDirectory.services.map(\.name)
        XCTAssertEqual(names, ["Quitline", "Lifeline", "Gambling Help Online", "Beyond Blue"])
        XCTAssertTrue(SupportDirectory.disclaimer.contains("not medical advice"))
        XCTAssertEqual(SupportDirectory.services[0].phoneDisplay, "13 7848")
    }

    func testWidgetLineMarksAnOpenBuildHabit() {
        let evaluation = evaluate(start: 1, today: 2, completed: [1])
        let line = WidgetSnapshotBuilder.line(
            id: UUID(),
            name: "Read",
            emoji: "📚",
            kind: .build,
            evaluation: evaluation
        )
        XCTAssertFalse(line.settled)
        XCTAssertEqual(line.streak, 1)
        XCTAssertEqual(WidgetSnapshotBuilder.openBuildCount([line]), 1)
    }

    func testDayStampCrossesMonthsAndLeapDay() {
        let feb28 = DayStamp(year: 2024, month: 2, day: 28)
        XCTAssertEqual(feb28.adding(days: 1, calendar: calendar), DayStamp(year: 2024, month: 2, day: 29))
        XCTAssertEqual(feb28.adding(days: 2, calendar: calendar), DayStamp(year: 2024, month: 3, day: 1))
        let common = DayStamp(year: 2025, month: 2, day: 28)
        XCTAssertEqual(common.adding(days: 1, calendar: calendar), DayStamp(year: 2025, month: 3, day: 1))
        XCTAssertEqual(DayStamp(key: "2026-04-03")?.key, "2026-04-03")
        XCTAssertNil(DayStamp(key: "nope"))
        let span = day(1).days(through: day(3), calendar: calendar)
        XCTAssertEqual(span, [day(1), day(2), day(3)])
    }

    func testStarfieldIsStable() {
        let first = StarfieldModel.makeStars(count: 8, seed: 7)
        let second = StarfieldModel.makeStars(count: 8, seed: 7)
        XCTAssertEqual(first, second)
        XCTAssertNotEqual(StarfieldModel.wrappedX(star: first[0], time: 0), StarfieldModel.wrappedX(star: first[0], time: 10_000))
    }

    func testBrandMatchesTheSingleConfigFile() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let text = try String(contentsOf: root.appendingPathComponent("Brand.xcconfig"), encoding: .utf8)
        var values: [String: String] = [:]
        for raw in text.split(separator: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("//") || line.hasPrefix("#") || line.hasPrefix("INFOPLIST") || line.hasPrefix("MARKETING") || line.hasPrefix("CURRENT") {
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = line[..<eq].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
            values[String(key)] = String(value)
        }
        XCTAssertEqual(Brand.displayName, values["SOLYOU_DISPLAY_NAME"])
        XCTAssertEqual(Brand.tagline, values["SOLYOU_TAGLINE"])
        XCTAssertEqual(Brand.company, values["SOLYOU_COMPANY"])
        XCTAssertEqual(Brand.maker, values["SOLYOU_MAKER"])
        XCTAssertEqual(Brand.region, values["SOLYOU_REGION"])
        XCTAssertEqual(Brand.bundleID, values["SOLYOU_BUNDLE_ID"])
        XCTAssertEqual(Brand.appGroupID, values["SOLYOU_APP_GROUP"])
        XCTAssertEqual(Brand.urlScheme, values["SOLYOU_URL_SCHEME"])
        XCTAssertEqual(Brand.notificationUsage, values["SOLYOU_NOTIFICATION_USAGE"])
        XCTAssertEqual(Brand.displayName, "Solyou")
        XCTAssertEqual(Brand.bundleID, "com.serpka.solyou")
    }

    private func day(_ value: Int) -> DayStamp {
        DayStamp(year: 2026, month: 4, day: 1).adding(days: value - 1, calendar: calendar)
    }

    private func evaluate(
        kind: HabitKind = .build,
        start: Int,
        today: Int,
        completed: [Int] = [],
        slips: [Int] = [],
        goal: Int = 30,
        celebrated: Set<Int> = []
    ) -> StreakEvaluation {
        var logs = completed.map { HabitLog(day: day($0), mark: .completed) }
        logs += slips.map { HabitLog(day: day($0), mark: .slip) }
        return StreakEngine.evaluate(
            kind: kind,
            start: day(start),
            today: day(today),
            goalDays: goal,
            logs: logs,
            celebrated: celebrated,
            calendar: calendar
        )
    }
}

private enum TestCalendar {
    static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "en_AU")
        return calendar
    }
}
