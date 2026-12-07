import SolyouCore
import SwiftUI

/// Liquid Glass chrome for iOS 26, with a darkened material fallback on iOS 17–25.
///
/// System controls (tab bar, navigation bar, sheets) pick up Liquid Glass on their own
/// once custom opaque backgrounds are removed. Custom cards and chips use `glassEffect`.
/// Reduce Transparency and Increase Contrast stay legible: solid fills, stronger edges.
enum SolyouGlassKind {
    case card
    case chip
    case chipSelected
    case circle
    case circleSelected
}

struct SolyouGlassBackground: ViewModifier {
    var kind: SolyouGlassKind = .card

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        switch kind {
        case .card:
            styled(content, shape: RoundedRectangle(cornerRadius: 18, style: .continuous))
        case .chip, .chipSelected:
            styled(content, shape: Capsule())
        case .circle, .circleSelected:
            styled(content, shape: Circle())
        }
    }

    @ViewBuilder
    private func styled<S: Shape>(_ content: Content, shape: S) -> some View {
        let strongEdge = contrast == .increased
        if reduceTransparency {
            content
                .background(reduceFill, in: shape)
                .overlay(shape.stroke(Color.white.opacity(strongEdge ? 0.85 : 0.28), lineWidth: strongEdge ? 1.5 : 1))
        } else if #available(iOS 26, *) {
            content
                .glassEffect(glass, in: shape)
                .overlay {
                    if strongEdge {
                        shape.stroke(Color.white.opacity(0.9), lineWidth: 1.5)
                    }
                }
        } else if kind == .chipSelected {
            content.background(Palette.gold.color, in: shape)
        } else if kind == .circleSelected {
            content.background(Palette.gold.color.opacity(0.22), in: shape)
        } else {
            content
                .background {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(Color.black.opacity(0.42))
                    }
                }
                .overlay(shape.stroke(Color.white.opacity(strongEdge ? 0.7 : 0.16), lineWidth: strongEdge ? 1.5 : 0.5))
        }
    }

    private var reduceFill: Color {
        switch kind {
        case .chipSelected:
            return Palette.gold.color
        case .circleSelected:
            return Palette.gold.color.opacity(0.35)
        case .card, .chip, .circle:
            return Color.black.opacity(0.94)
        }
    }

    @available(iOS 26, *)
    private var glass: Glass {
        switch kind {
        case .card, .chip, .circle:
            return .regular.interactive()
        case .chipSelected, .circleSelected:
            return .regular.tint(Palette.amber.color).interactive()
        }
    }
}

/// Secondary actions. iOS 26 uses `.glass`; earlier systems keep the button's own look.
struct SolyouGlassButton: ViewModifier {
    var tint: Color?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceTransparency {
            content
        } else if #available(iOS 26, *) {
            if let tint {
                content.tint(tint).buttonStyle(.glass)
            } else {
                content.buttonStyle(.glass)
            }
        } else {
            content
        }
    }
}

/// Primary actions. iOS 26 uses `.glassProminent`; earlier systems keep the gold capsule.
/// Toolbar items pass `fallbackToGold: false` so they stay compact before iOS 26.
struct SolyouProminentButton: ViewModifier {
    var fallbackToGold: Bool = true

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26, *), !reduceTransparency {
            content
                .tint(Palette.gold.color)
                .buttonStyle(.glassProminent)
        } else if fallbackToGold {
            content.buttonStyle(GoldButtonStyle())
        } else {
            content
        }
    }
}

struct SolyouTabChrome: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .toolbarBackground(Visibility.automatic, for: .tabBar)
                .toolbarColorScheme(.dark, for: .tabBar)
                .tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
                .toolbarBackground(Color.black, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
                .toolbarColorScheme(.dark, for: .tabBar)
        }
    }
}

struct SolyouOrbitNavigationChrome: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .toolbarBackground(Visibility.automatic, for: .navigationBar)
                .toolbarColorScheme(.dark, for: .navigationBar)
        } else {
            content.toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}

/// Sheet fill. On iOS 26 the system sheet is already Liquid Glass; this wash keeps type readable
/// without painting an opaque black plate over it.
struct SolyouSheetBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if reduceTransparency {
                Color.black
            } else if #available(iOS 26, *) {
                ZStack {
                    Color.black.opacity(0.46)
                    StarfieldView(animated: false)
                }
            } else {
                Color.black
            }
        }
        .ignoresSafeArea()
    }
}

/// Groups Liquid Glass shapes so nearby chips can blend. Before iOS 26 this is just the content.
struct SolyouGlassContainer<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: spacing, content: content)
        } else {
            content()
        }
    }
}
