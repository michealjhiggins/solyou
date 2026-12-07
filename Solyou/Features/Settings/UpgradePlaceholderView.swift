import SolyouCore
import SwiftUI

/// Shown only when `SolyouAccess` refuses another habit.
/// v1 leaves the limit unset, so this screen stays off the main path.
struct UpgradePlaceholderView: View {
    @Environment(\.dismiss) private var dismiss

    private let future = EntitlementPolicy(freeHabitLimit: 3, isPaid: false)

    var body: some View {
        NavigationStack {
            ZStack {
                SolyouSheetBackground()
                VStack(spacing: 16) {
                    Text("A fuller universe")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(Palette.ink.color)
                    Text(future.limitDescription)
                        .foregroundStyle(Palette.muted.color)
                        .multilineTextAlignment(.center)
                    Text("Payments are not part of this version of \(Brand.displayName).")
                        .font(.footnote)
                        .foregroundStyle(Palette.muted.color)
                        .multilineTextAlignment(.center)
                }
                .quietCard()
                .padding(32)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
