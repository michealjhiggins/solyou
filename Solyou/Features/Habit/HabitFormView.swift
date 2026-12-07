import SolyouCore
import SwiftData
import SwiftUI

struct HabitFormView: View {
    var habit: Habit?
    var onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortIndex) private var habits: [Habit]

    @State private var name = ""
    @State private var emoji = HabitRules.buildEmoji
    @State private var kind: HabitKind = .build
    @State private var why = ""
    @State private var goal = 30
    @State private var customGoal = false
    @State private var reminderEnabled = true
    @State private var reminderDate = HabitFormView.defaultReminder
    @State private var cleanSince = Date()
    @State private var attempted = false
    @State private var showSupport = false

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private static let emojis = [
        "✨", "🍃", "☀️", "🌙", "🔥", "💧", "🌿", "📚", "✍️", "🏃",
        "🧘", "💪", "🚶", "🥗", "☕", "🚭", "💸", "📵", "🧠", "🎯",
        "🎨", "🎵", "🙏", "💊", "🧼", "🏡", "💬", "❤️", "🍎", "🛌",
    ]

    private static var defaultReminder: Date {
        Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? .now
    }

    private var isEditing: Bool { habit != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                SolyouSheetBackground()
                Form {
                    Section {
                        TextField("Name", text: $name)
                            .accessibilityIdentifier("habitName")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Self.emojis, id: \.self) { symbol in
                                    Button {
                                        emoji = symbol
                                    } label: {
                                        emojiFace(symbol)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("emoji.\(symbol)")
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("Habit")
                    }

                    if isEditing {
                        Section {
                            Text(kind == .build ? "Build. Tap a day when you keep it." : "Quit. Clean days count on their own.")
                                .foregroundStyle(Palette.muted.color)
                        }
                    } else {
                        Section {
                            kindButton(.build, title: "Build", detail: "Tap a day when you keep it.")
                            kindButton(.quit, title: "Quit", detail: "Clean days count on their own. Tap only to log a slip.")
                        } header: {
                            Text("Kind")
                        }
                    }

                    Section {
                        TextField("Why this matters", text: $why, axis: .vertical)
                            .lineLimit(2...3)
                            .accessibilityIdentifier("habitWhy")
                    } header: {
                        Text("Why")
                    } footer: {
                        Text("This line is shown on the habit and in its reminder.")
                    }

                    Section {
                        HStack(spacing: 8) {
                            ForEach(HabitRules.goalPresets, id: \.self) { preset in
                                goalChip(preset)
                            }
                            Button {
                                customGoal = true
                            } label: {
                                chipFace("Custom", selected: customGoal)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("goal.custom")
                        }
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                        if customGoal {
                            TextField("Days", value: $goal, format: .number)
                                .keyboardType(.numberPad)
                                .accessibilityIdentifier("goalCustomField")
                        }
                    } header: {
                        Text("Goal")
                    }

                    if kind == .quit {
                        Section {
                            DatePicker(
                                "Clean since",
                                selection: $cleanSince,
                                in: ...Date(),
                                displayedComponents: .date
                            )
                        } footer: {
                            Text("Days since this date count as clean, unless you log a slip.")
                        }
                    }

                    Section {
                        Toggle("Daily reminder", isOn: $reminderEnabled)
                            .accessibilityIdentifier("reminderToggle")
                        if reminderEnabled {
                            DatePicker("Time", selection: $reminderDate, displayedComponents: .hourAndMinute)
                        }
                    } footer: {
                        Text("An evening nudge for open streaks lives in Settings.")
                    }

                    if kind == .quit {
                        Section {
                            Button("Australian support services") {
                                showSupport = true
                            }
                            Text(SupportDirectory.disclaimer)
                                .font(.footnote)
                                .foregroundStyle(Palette.muted.color)
                        }
                    }

                    if attempted && !HabitRules.isValidName(name) {
                        Section {
                            Text("Give the habit a name.")
                                .foregroundStyle(Palette.amber.color)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(isEditing ? "Edit habit" : "New habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .accessibilityIdentifier("saveHabit")
                        .modifier(SolyouProminentButton(fallbackToGold: false))
                }
            }
            .sheet(isPresented: $showSupport) {
                NavigationStack {
                    SupportResourcesView()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showSupport = false }
                            }
                        }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: load)
    }

    private func kindButton(_ value: HabitKind, title: String, detail: String) -> some View {
        Button {
            kind = value
            if emoji == HabitRules.buildEmoji || emoji == HabitRules.quitEmoji {
                emoji = value == .quit ? HabitRules.quitEmoji : HabitRules.buildEmoji
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(Palette.ink.color)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Palette.muted.color)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                if kind == value {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Palette.gold.color)
                }
            }
        }
        .accessibilityIdentifier(value == .build ? "kindBuild" : "kindQuit")
    }

    private func goalChip(_ preset: Int) -> some View {
        let selected = !customGoal && goal == preset
        return Button {
            customGoal = false
            goal = preset
        } label: {
            chipFace("\(preset)", selected: selected)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("goal.\(preset)")
    }

    /// Solid gold remains the selected chip before iOS 26, and whenever transparency is reduced.
    private var selectedChipIsSolid: Bool {
        if reduceTransparency { return true }
        if #available(iOS 26, *) { return false }
        return true
    }

    @ViewBuilder
    private func emojiFace(_ symbol: String) -> some View {
        let face = Text(symbol)
            .font(.title3)
            .frame(width: 40, height: 40)
        if emoji == symbol {
            face.modifier(SolyouGlassBackground(kind: .circleSelected))
        } else {
            face.background(Color.white.opacity(0.04), in: Circle())
        }
    }

    private func chipFace(_ title: String, selected: Bool) -> some View {
        Text(title)
            .font(.subheadline.weight(.medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .foregroundStyle(selected && selectedChipIsSolid ? Color.black : Palette.ink.color)
            .modifier(SolyouGlassBackground(kind: selected ? .chipSelected : .chip))
    }

    private func load() {
        guard let habit else { return }
        name = habit.name
        emoji = habit.emoji
        kind = habit.kind
        why = habit.whyText
        goal = habit.goalDays
        customGoal = !HabitRules.goalPresets.contains(habit.goalDays)
        reminderEnabled = habit.reminderEnabled
        reminderDate = Calendar.current.date(
            from: DateComponents(hour: habit.reminderHour, minute: habit.reminderMinute)
        ) ?? Self.defaultReminder
        cleanSince = habit.createdAt
    }

    private func save() {
        attempted = true
        let trimmed = HabitRules.normalizedName(name)
        guard !trimmed.isEmpty else { return }
        if habit == nil && !SolyouAccess.current.canAddHabit(activeCount: habits.count) {
            return
        }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: reminderDate)
        let hour = min(23, max(0, parts.hour ?? 9))
        let minute = min(59, max(0, parts.minute ?? 0))
        let resolvedGoal = HabitRules.goal(goal)
        let symbol = HabitRules.normalizedEmoji(emoji)
        let reason = HabitRules.normalizedWhy(why)

        if let habit {
            habit.name = trimmed
            habit.emoji = symbol
            habit.whyText = reason
            habit.goalDays = resolvedGoal
            habit.reminderEnabled = reminderEnabled
            habit.reminderHour = hour
            habit.reminderMinute = minute
            if habit.kind == .quit {
                habit.createdAt = Calendar.current.startOfDay(for: min(cleanSince, Date()))
            }
            try? context.save()
        } else {
            let created = Habit(
                name: trimmed,
                emoji: symbol,
                kind: kind,
                whyText: reason,
                goalDays: resolvedGoal,
                createdAt: kind == .quit ? Calendar.current.startOfDay(for: min(cleanSince, Date())) : Clock.now,
                reminderEnabled: reminderEnabled,
                reminderHour: hour,
                reminderMinute: minute,
                sortIndex: (habits.map(\.sortIndex).max() ?? -1) + 1
            )
            context.insert(created)
            try? context.save()
        }

        let ask = reminderEnabled && !Clock.isUITesting
        onSaved()
        dismiss()
        if ask {
            Task {
                _ = await ReminderScheduler.requestAuthorization()
                onSaved()
            }
        }
    }
}
