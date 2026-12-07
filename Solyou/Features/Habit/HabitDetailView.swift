import SolyouCore
import SwiftData
import SwiftUI

struct HabitDetailView: View {
    var habit: Habit
    var onChanged: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(UniverseMotion.self) private var motion

    @State private var editing = false
    @State private var confirmDelete = false
    @State private var confirmSlip = false
    @State private var shareURL: URL?

    var body: some View {
        let evaluation = habit.evaluation(today: Clock.today)
        let start = DayStamp.from(habit.createdAt, calendar: .current)
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView(animated: false)
            ScrollView {
                VStack(spacing: 22) {
                    header(evaluation)
                    stats(evaluation)
                    ring(evaluation)
                    if !habit.whyText.isEmpty {
                        Text(habit.whyText)
                            .font(.body)
                            .foregroundStyle(Palette.ink.color)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .quietCard()
                    }
                    Text(HabitSummary.freezeText(held: evaluation.freezesHeld))
                        .font(.footnote)
                        .foregroundStyle(Palette.muted.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if habit.kind == .quit {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(SupportDirectory.disclaimer)
                                .font(.footnote)
                                .foregroundStyle(Palette.muted.color)
                            NavigationLink("Australian support services") {
                                SupportResourcesView()
                            }
                            .font(.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .quietCard()
                    }
                    primary(evaluation)
                    CalendarMonthView(evaluation: evaluation, start: start)
                        .quietCard()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Milestones")
                            .font(.headline)
                            .foregroundStyle(Palette.ink.color)
                            .padding(.bottom, 4)
                        ForEach(StreakEngine.milestones, id: \.self) { days in
                            MilestoneRow(
                                days: days,
                                unlocked: evaluation.earnedMilestones.contains(days)
                            ) {
                                share(days: days)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .quietCard()
                    Text(reminderLine)
                        .font(.footnote)
                        .foregroundStyle(Palette.muted.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Remove habit", role: .destructive) {
                        confirmDelete = true
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Palette.slip.color)
                    .modifier(SolyouGlassButton(tint: Palette.slip.color))
                }
                .padding(20)
            }
        }
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $editing) {
            HabitFormView(habit: habit, onSaved: onChanged)
        }
        .sheet(isPresented: sharePresented) {
            if let shareURL {
                VStack(spacing: 16) {
                    ShareLink(item: shareURL) {
                        Text("Share card")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .modifier(SolyouProminentButton())
                    Button("Close") { self.shareURL = nil }
                        .font(.body.weight(.medium))
                        .foregroundStyle(Palette.gold.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .modifier(SolyouGlassButton())
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SolyouSheetBackground())
                .presentationDetents([.height(230)])
            }
        }
        .confirmationDialog("Remove this habit?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                context.delete(habit)
                try? context.save()
                onChanged()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its history is deleted from this device.")
        }
        .confirmationDialog("Log a slip?", isPresented: $confirmSlip, titleVisibility: .visible) {
            Button("Log slip", role: .destructive) {
                try? HabitEditing.setMark(.slip, on: habit, day: Clock.today, context: context)
                Haptics.tap()
                onChanged()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                evaluation.freezesHeld > 0
                    ? "The slip stays on your record. A freeze will keep the streak."
                    : "The slip stays on your record and ends the current clean streak."
            )
        }
    }

    private var sharePresented: Binding<Bool> {
        Binding(get: { shareURL != nil }, set: { if !$0 { shareURL = nil } })
    }

    private var reminderLine: String {
        guard habit.reminderEnabled else { return "No daily reminder." }
        var parts = DateComponents()
        parts.hour = habit.reminderHour
        parts.minute = habit.reminderMinute
        let date = Calendar.current.date(from: parts) ?? .now
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "Daily reminder at \(formatter.string(from: date))."
    }

    private func header(_ evaluation: StreakEvaluation) -> some View {
        VStack(spacing: 8) {
            PlanetView(
                emoji: habit.emoji,
                name: habit.name,
                streakText: HabitSummary.streakText(kind: habit.kind, days: evaluation.currentStreak),
                level: evaluation.planetLevel,
                tint: PlanetTint.color(for: habit.id),
                diameter: 92 * evaluation.planetLevel.relativeSize,
                showName: false,
                pulse: motion.pulsedHabitID == habit.id
            )
            Text(HabitSummary.streakText(kind: habit.kind, days: evaluation.currentStreak))
                .font(.title2.weight(.medium))
                .foregroundStyle(Palette.ink.color)
            Text(HabitSummary.bestText(days: evaluation.bestStreak))
                .font(.subheadline)
                .foregroundStyle(Palette.muted.color)
        }
        .frame(maxWidth: .infinity)
    }

    private func stats(_ evaluation: StreakEvaluation) -> some View {
        HStack {
            stat("Now", value: "\(evaluation.currentStreak)")
            stat("Best", value: "\(evaluation.bestStreak)")
            stat("Freezes", value: "\(evaluation.freezesHeld)")
        }
        .quietCard()
    }

    private func stat(_ title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.medium))
                .foregroundStyle(Palette.goldLight.color)
            Text(title)
                .font(.caption)
                .foregroundStyle(Palette.muted.color)
        }
        .frame(maxWidth: .infinity)
    }

    private func ring(_ evaluation: StreakEvaluation) -> some View {
        HStack(spacing: 16) {
            ProgressRing(progress: evaluation.goalProgress)
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(HabitSummary.goalCaption(
                    current: evaluation.currentStreak,
                    goal: evaluation.goalDays,
                    reached: evaluation.goalReached
                ))
                .foregroundStyle(Palette.ink.color)
                if evaluation.goalReached {
                    Text("Goal reached")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Palette.gold.color)
                }
            }
            Spacer()
        }
        .quietCard()
    }

    @ViewBuilder
    private func primary(_ evaluation: StreakEvaluation) -> some View {
        switch habit.kind {
        case .build:
            if evaluation.today == .completed {
                VStack(spacing: 8) {
                    Text("Kept today")
                        .foregroundStyle(Palette.gold.color)
                    Button("Undo today") {
                        try? HabitEditing.clearMark(on: habit, day: Clock.today, context: context)
                        onChanged()
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.muted.color)
                    .modifier(SolyouGlassButton())
                }
            } else {
                Button {
                    try? HabitEditing.setMark(.completed, on: habit, day: Clock.today, context: context)
                    Haptics.tap()
                    motion.pulse(habit.id)
                    onChanged()
                } label: {
                    Text("Keep today")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .modifier(SolyouProminentButton())
                .accessibilityIdentifier("keepToday")
            }
        case .quit:
            if evaluation.today == .slip || evaluation.today == .protectedSlip {
                VStack(spacing: 8) {
                    Text("Slip recorded today")
                        .foregroundStyle(Palette.slip.color)
                    Button("Remove today's slip") {
                        try? HabitEditing.clearMark(on: habit, day: Clock.today, context: context)
                        onChanged()
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.muted.color)
                    .modifier(SolyouGlassButton())
                }
            } else {
                Button("Log a slip") { confirmSlip = true }
                    .font(.body.weight(.medium))
                    .foregroundStyle(Palette.slip.color)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .modifier(SolyouGlassButton(tint: Palette.slip.color))
            }
        }
    }

    private func share(days: Int) {
        shareURL = MilestoneCard.render(habit: habit, days: days)
    }
}
