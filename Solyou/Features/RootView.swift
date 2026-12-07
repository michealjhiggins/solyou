import SolyouCore
import SwiftData
import SwiftUI

struct CelebrationTicket: Identifiable, Equatable {
    var habitID: UUID
    var days: Int
    var id: String { "\(habitID.uuidString)-\(days)" }
}

enum AppTab: Hashable {
    case universe
    case today
    case settings
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortIndex) private var habits: [Habit]
    @Query private var settingsRows: [AppSettings]
    @Environment(\.scenePhase) private var scenePhase

    @State private var tab: AppTab = .universe
    @State private var universePath = NavigationPath()
    @State private var todayPath = NavigationPath()
    @State private var showAdd = false
    @State private var showUpgrade = false
    @State private var celebration: CelebrationTicket?
    @State private var motion = UniverseMotion()

    var body: some View {
        TabView(selection: $tab) {
            if ModuleRegistry.shipped.contains(.universe) {
                NavigationStack(path: $universePath) {
                    OrbitHomeView(habits: habits, onAdd: presentAdd)
                        .navigationDestination(for: UUID.self) { id in
                            detail(id)
                        }
                }
                .tabItem { Label("Universe", systemImage: "sun.max") }
                .tag(AppTab.universe)

                NavigationStack(path: $todayPath) {
                    TodayListView(habits: habits, onAdd: presentAdd) {
                        Task { await refreshSideEffects() }
                    }
                        .navigationDestination(for: UUID.self) { id in
                            detail(id)
                        }
                }
                .tabItem { Label("Today", systemImage: "checklist") }
                .tag(AppTab.today)
            }

            NavigationStack {
                SettingsView(settings: settingsRows.first, habits: habits) {
                    Task { await refreshSideEffects() }
                }
            }
            .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
            .tag(AppTab.settings)
        }
        .toolbarBackground(.black, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .environment(motion)
        .sheet(isPresented: $showAdd) {
            HabitFormView(habit: nil) {
                Task { await refreshSideEffects() }
            }
        }
        .sheet(isPresented: $showUpgrade) {
            UpgradePlaceholderView()
        }
        .fullScreenCover(item: $celebration) { ticket in
            celebrationCover(ticket)
        }
        .onOpenURL(perform: open)
        .task {
            prepareStore()
            NotificationRouter.shared.onOpenHabit = { id in
                tab = .universe
                universePath.append(id)
            }
            await refreshSideEffects()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await refreshSideEffects() }
        }
    }

    @ViewBuilder
    private func detail(_ id: UUID) -> some View {
        if let habit = habits.first(where: { $0.id == id }) {
            HabitDetailView(habit: habit) {
                Task { await refreshSideEffects() }
            }
        } else {
            Text("This habit has been removed.")
                .foregroundStyle(Palette.muted.color)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
        }
    }

    @ViewBuilder
    private func celebrationCover(_ ticket: CelebrationTicket) -> some View {
        if let habit = habits.first(where: { $0.id == ticket.habitID }) {
            MilestoneCelebrationView(habit: habit, days: ticket.days) {
                try? HabitEditing.markCelebrated(habit, today: Clock.today, context: context)
                celebration = nil
                Task { await refreshSideEffects() }
            }
        } else {
            Color.black
                .onAppear { celebration = nil }
        }
    }

    private func presentAdd() {
        if SolyouAccess.current.canAddHabit(activeCount: habits.count) {
            showAdd = true
        } else {
            showUpgrade = true
        }
    }

    private func open(_ url: URL) {
        guard url.scheme == Brand.urlScheme else { return }
        if url.host == "today" {
            tab = .today
            return
        }
        guard url.host == "habit" else { return }
        let token = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let id = UUID(uuidString: token) else { return }
        tab = .universe
        universePath.append(id)
    }

    private func prepareStore() {
        let storedSettings = (try? context.fetch(FetchDescriptor<AppSettings>())) ?? []
        if storedSettings.isEmpty {
            context.insert(AppSettings())
        }
        if Clock.shouldResetStore {
            let existing = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
            existing.forEach(context.delete)
        }
        try? context.save()
    }

    private func refreshSideEffects() async {
        for habit in habits {
            HabitEditing.clearCelebrationsIfBroken(habit, today: Clock.today)
        }
        try? context.save()
        if celebration == nil {
            for habit in habits {
                let evaluation = habit.evaluation(today: Clock.today)
                if let days = evaluation.headlineMilestone {
                    celebration = CelebrationTicket(habitID: habit.id, days: days)
                    Haptics.celebrate()
                    break
                }
            }
        }
        await ReminderScheduler.reschedule(habits: habits, settings: settingsRows.first)
    }
}
