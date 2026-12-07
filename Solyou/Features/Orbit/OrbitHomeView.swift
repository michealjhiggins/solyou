import SolyouCore
import SwiftUI

private struct OrbitItem: Identifiable {
    var index: Int
    var habit: Habit
    var evaluation: StreakEvaluation
    var id: UUID { habit.id }
}

struct OrbitHomeView: View {
    var habits: [Habit]
    var onAdd: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(UniverseMotion.self) private var motion

    var body: some View {
        let presence = sunPresence
        let evaluations = habits.map { habit in
            (habit, habit.evaluation(today: Clock.today))
        }
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView()
            GeometryReader { geo in
                solarSystem(in: geo.size, presence: presence, evaluations: evaluations)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .modifier(SolyouOrbitNavigationChrome())
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(Brand.company)
                        .font(.system(size: 10, weight: .medium))
                        .tracking(2.6)
                        .foregroundStyle(Palette.muted.color)
                    Text(Brand.displayName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Palette.ink.color)
                }
                .accessibilityElement(children: .combine)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityIdentifier("addHabit")
                .accessibilityLabel("Add a habit")
                .modifier(SolyouGlassButton())
            }
        }
    }

    private var sunPresence: SunPresence {
        StreakEngine.sunPresence(
            habits: habits.map { habit in
                HabitSunInput(
                    kind: habit.kind,
                    start: DayStamp.from(habit.createdAt, calendar: .current),
                    logs: habit.logs()
                )
            },
            today: Clock.today,
            calendar: .current
        )
    }

    private func solarSystem(
        in size: CGSize,
        presence: SunPresence,
        evaluations: [(Habit, StreakEvaluation)]
    ) -> some View {
        let motionEnabled = !reduceMotion
        let slots = OrbitLayout.slots(for: evaluations.count)
        let items = evaluations.enumerated().map { offset, pair in
            OrbitItem(index: offset, habit: pair.0, evaluation: pair.1)
        }
        let ringCount = max(Set(slots.map(\.ring)).count, 1)
        let sunDiameter = min(120, max(84, min(size.width, size.height) * 0.26)) * presence.scale
        let minRadius = sunDiameter / 2 + 48
        let maxRadius = max(minRadius + 28, min(size.width, size.height) * 0.40)
        let showNames = evaluations.count <= 8

        return SolyouGlassContainer(spacing: 8) {
            TimelineView(.animation(minimumInterval: motionEnabled ? 1.0 / 30.0 : 3600, paused: !motionEnabled)) { timeline in
            let time = motionEnabled ? timeline.date.timeIntervalSinceReferenceDate : 0
            ZStack {
                SunView(presence: presence, diameter: sunDiameter)
                ForEach(items) { item in
                    let index = item.index
                    if slots.indices.contains(index) {
                        let slot = slots[index]
                        let span = ringCount == 1 ? 0.62 : CGFloat(slot.ring) / CGFloat(max(ringCount - 1, 1))
                        let radius = minRadius + (maxRadius - minRadius) * span
                        let angle = OrbitLayout.angle(slot: slot, time: time)
                        let base: CGFloat = evaluations.count > 8 ? 34 : 46
                        let diameter = base * item.evaluation.planetLevel.relativeSize
                        NavigationLink(value: item.habit.id) {
                            PlanetView(
                                emoji: item.habit.emoji,
                                name: item.habit.name,
                                streakText: HabitSummary.streakText(kind: item.habit.kind, days: item.evaluation.currentStreak),
                                level: item.evaluation.planetLevel,
                                tint: PlanetTint.color(for: item.habit.id),
                                diameter: diameter,
                                showName: showNames,
                                pulse: motion.pulsedHabitID == item.habit.id
                            )
                        }
                        .buttonStyle(.plain)
                        .offset(x: CGFloat(cos(angle)) * radius, y: CGFloat(sin(angle)) * radius)
                    }
                }
                if evaluations.isEmpty {
                    VStack(spacing: 8) {
                        Text(Brand.tagline)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(Palette.ink.color)
                            .multilineTextAlignment(.center)
                        Text("Add a habit. It takes a place in orbit.")
                            .font(.footnote)
                            .foregroundStyle(Palette.muted.color)
                            .multilineTextAlignment(.center)
                    }
                    .quietCard()
                    .padding(.horizontal, 28)
                    .offset(y: sunDiameter / 2 + 72)
                }
            }
            .frame(width: size.width, height: size.height)
            }
        }
    }
}
