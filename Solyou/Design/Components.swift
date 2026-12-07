import SolyouCore
import SwiftUI
import UIKit

struct QuietCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

extension View {
    func quietCard() -> some View {
        modifier(QuietCard())
    }
}

struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    colors: [Palette.goldLight.color, Palette.amber.color],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: Capsule()
            )
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(
                    LinearGradient(
                        colors: [Palette.goldLight.color, Palette.amber.color],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: progress)
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int((progress * 100).rounded())) percent")
    }
}

struct SunView: View {
    var presence: SunPresence
    var diameter: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Palette.amber.color.opacity(0.20 * presence.glow))
                .frame(width: diameter * 1.85, height: diameter * 1.85)
                .blur(radius: 16)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white,
                            Palette.goldLight.color,
                            Palette.gold.color,
                            Palette.amber.color.opacity(0.15),
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter * 0.55
                    )
                )
                .frame(width: diameter, height: diameter)
                .shadow(color: Palette.amber.color.opacity(0.9 * presence.glow), radius: 16 + 18 * presence.glow)
            Text("You")
                .font(.system(size: max(11, diameter * 0.14), weight: .medium))
                .tracking(1.4)
                .foregroundStyle(Color.black.opacity(0.72))
        }
        .scaleEffect(breathing && !reduceMotion ? 1.035 : 1)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 4.8).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You, the centre of this system. \(presence.line).")
    }
}

struct PlanetView: View {
    var emoji: String
    var name: String
    var streakText: String
    var level: PlanetLevel
    var tint: Color
    var diameter: CGFloat
    var showName: Bool
    var pulse: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.22 * level.glow))
                        .frame(width: diameter * 1.45, height: diameter * 1.45)
                        .blur(radius: 8)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [tint.opacity(0.95), tint.opacity(0.45 * level.brightness), Color.black.opacity(0.2)],
                                center: .init(x: 0.38, y: 0.35),
                                startRadius: 0,
                                endRadius: diameter * 0.72
                            )
                        )
                        .frame(width: diameter, height: diameter)
                        .shadow(color: tint.opacity(0.95 * level.glow), radius: 3 + 16 * level.glow)
                    Text(emoji)
                        .font(.system(size: diameter * 0.42))
                }
                .opacity(0.42 + 0.58 * level.brightness)
            if showName {
                Text(name)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.ink.color.opacity(0.88))
                    .lineLimit(1)
                    .frame(width: 84)
            }
        }
        .scaleEffect(!reduceMotion && pulse ? 1.14 : 1)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.64), value: pulse)
        .accessibilityLabel("\(name), \(streakText)")
        .accessibilityHint("Opens this habit")
    }
}

enum PlanetTint {
    static func color(for id: UUID) -> Color {
        let uuid = id.uuid
        let mixed = Int(uuid.0) &+ Int(uuid.3) &* 3 &+ Int(uuid.8) &* 5
        let hue = 0.05 + Double(abs(mixed) % 18) / 180
        return Color(hue: hue, saturation: 0.62, brightness: 0.96)
    }
}

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func celebrate() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
