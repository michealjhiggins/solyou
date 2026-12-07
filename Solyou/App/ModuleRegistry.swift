import Foundation

/// Feature areas the shell can host.
///
/// v1 ships the habit universe only. Personal finance — budgets, bills, and
/// savings — should arrive as another case with its own models and screens,
/// rather than fields added to a habit.
enum AppModule: String {
    case universe
}

enum ModuleRegistry {
    static let shipped: [AppModule] = [.universe]
}
