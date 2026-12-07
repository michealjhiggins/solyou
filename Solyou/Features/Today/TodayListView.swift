import SolyouCore
import SwiftData
import SwiftUI

struct TodayListView: View {
    var habits: [Habit]
    var onAdd: () -> Void
    var onChanged: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(UniverseMotion.self) private var motion
    @State private var slipHabit: Habit?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView(animated: false)
            if habits.isEmpty {
                VStack(spacing: 8) {
                    Text("Nothing in orbit yet")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Palette.ink.color)
                    Text("A habit you build, or one you are leaving behind.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.muted.color)
                        .multilineTextAlignment(.center)
                }
                .quietCard()
                .padding(.horizontal, 28)
            } else {
                List {
                    Section {
                        ForEach(habits) { habit in
                            row(habit)
                                .listRowBackground(Color.white.opacity(0.04))
                                .listRowSeparatorTint(Color.white.opacity(0.08))
                        }
                    } header: {
                        Text(header)
                            .foregroundStyle(Palette.muted.color)
                            .textCase(nil)
                            .font(.subheadline)
                    }
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .frame(width: 44, height: 44)
                }
                .accessibilityIdentifier("addHabit")
                .accessibilityLabel("Add a habit")
                .modifier(SolyouGlassButton())
            }
        }
        .confirmationDialog(
            "Log a slip?",
            isPresented: slipPresented,
            titleVisibility: .visible,
            presenting: slipHabit
        ) { habit in
            Button("Log slip", role: .destructive) {
                logSlip(habit)
            }
            Button("Cancel", role: .cancel) {}
        } message: { habit in
            Text(slipMessage(habit))
        }
    }

    private var header: String {
        let open = habits.filter { habit in
            habit.kind == .build && habit.evaluation(today: Clock.today).today != .completed
        }.count
        if open == 0 { return "Everything open has been kept." }
        if open == 1 { return "1 habit still open today." }
        return "\(open) habits still open today."
    }

    private var slipPresented: Binding<Bool> {
        Binding(
            get: { slipHabit != nil },
            set: { if !$0 { slipHabit = nil } }
        )
    }

    @ViewBuilder
    private func row(_ habit: Habit) -> some View {
        let evaluation = habit.evaluation(today: Clock.today)
        HStack(spacing: 12) {
            NavigationLink(value: habit.id) {
                HStack(spacing: 12) {
                    Text(habit.emoji)
                        .font(.title3)
                        .frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(habit.name)
                            .foregroundStyle(Palette.ink.color)
                            .lineLimit(1)
                        Text(HabitSummary.streakText(kind: habit.kind, days: evaluation.currentStreak))
                            .font(.subheadline)
                            .foregroundStyle(Palette.muted.color)
                    }
                }
            }
            Spacer(minLength: 8)
            action(habit, evaluation: evaluation)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func action(_ habit: Habit, evaluation: StreakEvaluation) -> some View {
        switch habit.kind {
        case .build:
            let done = evaluation.today == .completed
            Button {
                guard !done else { return }
                complete(habit)
            } label: {
                Image(systemName: done ? "checkmark" : "circle")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(done ? Color.black : Palette.gold.color)
                    .frame(width: 44, height: 44)
                    .background(done ? Palette.gold.color : Color.clear, in: Circle())
                    .overlay(Circle().stroke(Palette.gold.color.opacity(done ? 0 : 0.8), lineWidth: 1.5))
            }
            .buttonStyle(.borderless)
            .disabled(done)
            .accessibilityIdentifier(done ? "completed.\(habit.name)" : "complete.\(habit.name)")
            .accessibilityLabel(done ? "Kept today" : "Keep today")
        case .quit:
            if evaluation.today == .slip || evaluation.today == .protectedSlip {
                Text("Recorded")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.slip.color)
                    .frame(minWidth: 44, minHeight: 44)
            } else {
                Button("Log a slip") {
                    slipHabit = habit
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Palette.muted.color)
                .frame(minHeight: 44)
                .buttonStyle(.borderless)
                .modifier(SolyouGlassButton())
                .accessibilityIdentifier("slip.\(habit.name)")
            }
        }
    }

    private func complete(_ habit: Habit) {
        do {
            try HabitEditing.setMark(.completed, on: habit, day: Clock.today, context: context)
            Haptics.tap()
            motion.pulse(habit.id)
            onChanged()
        } catch {}
    }

    private func logSlip(_ habit: Habit) {
        do {
            try HabitEditing.setMark(.slip, on: habit, day: Clock.today, context: context)
            Haptics.tap()
            onChanged()
        } catch {}
    }

    private func slipMessage(_ habit: Habit) -> String {
        let evaluation = habit.evaluation(today: Clock.today)
        if evaluation.freezesHeld > 0 {
            return "The slip stays on your record. A freeze will keep the streak."
        }
        return "The slip stays on your record and ends the current clean streak."
    }
}
