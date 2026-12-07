import Foundation

/// Decides whether another habit can be added.
///
/// v1 ships with `freeHabitLimit == nil`, which means unlimited.
/// A later update can set the limit to 3 and pass `isPaid` from a purchase
/// without changing the screens that call `canAddHabit`.
public struct EntitlementPolicy: Sendable, Equatable {
    public var freeHabitLimit: Int?
    public var isPaid: Bool

    public init(freeHabitLimit: Int? = nil, isPaid: Bool = false) {
        self.freeHabitLimit = freeHabitLimit
        self.isPaid = isPaid
    }

    public func canAddHabit(activeCount: Int) -> Bool {
        if isPaid { return true }
        guard let freeHabitLimit else { return true }
        return activeCount < freeHabitLimit
    }

    public var limitDescription: String {
        guard let freeHabitLimit else { return "Unlimited habits." }
        return "Free includes \(freeHabitLimit) habits."
    }
}

public enum SolyouAccess {
    public static let current = EntitlementPolicy(freeHabitLimit: nil, isPaid: false)
}
