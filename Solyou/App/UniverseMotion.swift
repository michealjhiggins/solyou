import Foundation

@MainActor
@Observable
final class UniverseMotion {
    var pulsedHabitID: UUID?

    func pulse(_ id: UUID) {
        pulsedHabitID = id
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 700_000_000)
            if pulsedHabitID == id {
                pulsedHabitID = nil
            }
        }
    }
}
