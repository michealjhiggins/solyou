import SolyouCore
import SwiftUI

struct MilestoneCelebrationView: View {
    var habit: Habit
    var days: Int
    var onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cardURL: URL?
    @State private var burst = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView(animated: !reduceMotion)
            if !reduceMotion {
                burstField
            }
            VStack(spacing: 18) {
                Text(Brand.displayName)
                    .font(.caption.weight(.medium))
                    .tracking(3)
                    .foregroundStyle(Palette.muted.color)
                Text(habit.emoji)
                    .font(.system(size: 64))
                    .shadow(color: Palette.amber.color.opacity(0.8), radius: 16)
                Text("\(days)")
                    .font(.system(size: 88, weight: .thin))
                    .foregroundStyle(Palette.goldLight.color)
                    .accessibilityIdentifier("milestone.days")
                Text(days == 1 ? "DAY" : "DAYS")
                    .font(.caption.weight(.medium))
                    .tracking(6)
                    .foregroundStyle(Palette.gold.color)
                Text(habit.name)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Palette.ink.color)
                Text(habit.whyText.isEmpty ? "A planet just grew brighter." : habit.whyText)
                    .font(.subheadline)
                    .foregroundStyle(Palette.muted.color)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer(minLength: 12)
                if let cardURL {
                    ShareLink(item: cardURL) {
                        Text("Share card")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .modifier(SolyouProminentButton())
                    .accessibilityIdentifier("milestone.share")
                }
                Button(action: onContinue) {
                    Text("Continue")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Palette.gold.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .modifier(SolyouGlassButton())
                .accessibilityIdentifier("milestone.continue")
            }
            .padding(28)
        }
        .task {
            cardURL = MilestoneCard.render(habit: habit, days: days)
        }
    }

    private var burstField: some View {
        ZStack {
            ForEach(0..<18, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? Palette.goldLight.color : Palette.amber.color)
                    .frame(width: 5, height: 5)
                    .offset(y: burst ? -180 : -24)
                    .rotationEffect(.degrees(Double(index) / 18 * 360))
                    .opacity(burst ? 0 : 0.9)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeOut(duration: 1.15)) {
                burst = true
            }
        }
    }
}

struct MilestoneCardView: View {
    var emoji: String
    var name: String
    var why: String
    var days: Int

    var body: some View {
        VStack(spacing: 12) {
            Text(Brand.displayName.uppercased())
                .font(.system(size: 12, weight: .medium))
                .tracking(4)
                .foregroundStyle(Palette.gold.color)
            Spacer(minLength: 0)
            ZStack {
                Circle()
                    .fill(Palette.amber.color.opacity(0.35))
                    .frame(width: 120, height: 120)
                    .blur(radius: 16)
                Text(emoji)
                    .font(.system(size: 68))
            }
            Text("\(days)")
                .font(.system(size: 84, weight: .thin))
                .foregroundStyle(Palette.goldLight.color)
            Text(days == 1 ? "DAY" : "DAYS")
                .font(.system(size: 12, weight: .medium))
                .tracking(6)
                .foregroundStyle(Palette.gold.color)
            Text(name)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Palette.ink.color)
                .multilineTextAlignment(.center)
            if !why.isEmpty {
                Text(why)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.muted.color)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            Spacer(minLength: 0)
            Text(Brand.tagline)
                .font(.system(size: 12))
                .foregroundStyle(Palette.ink.color.opacity(0.8))
                .multilineTextAlignment(.center)
            Text(Brand.company)
                .font(.system(size: 10, weight: .medium))
                .tracking(2.4)
                .foregroundStyle(Palette.muted.color)
        }
        .padding(32)
        .frame(width: 360, height: 450)
        .background(Color.black)
        .foregroundStyle(Palette.ink.color)
    }
}

enum MilestoneCard {
    @MainActor
    static func render(habit: Habit, days: Int) -> URL? {
        let view = MilestoneCardView(emoji: habit.emoji, name: habit.name, why: habit.whyText, days: days)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard let data = renderer.uiImage?.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("solyou-\(habit.id.uuidString)-\(days).png")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}

struct MilestoneRow: View {
    var days: Int
    var unlocked: Bool
    var share: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(days) days")
                    .foregroundStyle(unlocked ? Palette.ink.color : Palette.muted.color)
                Text(unlocked ? "Reached" : "Ahead")
                    .font(.caption)
                    .foregroundStyle(Palette.muted.color)
            }
            Spacer()
            if unlocked {
                Button("Share", action: share)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.gold.color)
            }
        }
        .padding(.vertical, 4)
    }
}
