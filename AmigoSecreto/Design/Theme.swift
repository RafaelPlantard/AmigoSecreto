import SwiftUI
import UIKit

/// Light mode uses iOS system colors so the app feels first-party; dark mode keeps the warm
/// custom palette. Red is the single tint. See docs/DESIGN.md.
enum Theme {
    static let background = Color(light: .systemGroupedBackground, dark: 0x211B1B)
    static let card = Color(light: .secondarySystemGroupedBackground, dark: 0x302625)
    static let ink = Color(light: .label, dark: 0xFFF4E4)
    static let inkSoft = Color(light: .secondaryLabel, dark: 0xD8CCC0)
    static let separator = Color(light: .separator, dark: 0x4B4038)

    static let brandRed = Color(light: 0xC62B3A, dark: 0xFF9AA1)
    static let pine = Color(light: 0x1F7A54, dark: 0x98D9B6)
    static let gold = Color(light: 0x9A5F00, dark: 0xFFD277)
    /// Label on a brandRed fill: white in light, dark card color on the pink dark-mode fill.
    static let onBrand = Color(light: 0xFFFFFF, dark: 0x302625)

    /// Solid avatar fills, all readable with white initials.
    static let avatarPalette: [Color] = [
        Color(hex: 0xC62B3A), Color(hex: 0x1F7A54), Color(hex: 0xC77700),
        Color(hex: 0x5E5CE6), Color(hex: 0x0A84A5), Color(hex: 0xBF3A7A),
    ]

    static let groupEmojis = ["🎄", "🎁", "⭐", "🔔", "🍰", "🥂", "🧦", "🎶", "❄️", "🏢", "⛪", "🏖️"]

    static let margin: CGFloat = 20
    static let corner: CGFloat = 20

    static func revealFont() -> Font { .system(size: 48, weight: .bold, design: .rounded) }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }

    init(light: UIColor, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : light.resolvedColor(with: traits)
        })
    }
}

// MARK: - Buttons

extension View {
    /// Full-width primary action: Liquid Glass prominent on iOS 26+, bordered prominent before.
    func primaryAction() -> some View { modifier(PrimaryActionModifier()) }

    /// Secondary action next to the primary one.
    func secondaryAction() -> some View { modifier(SecondaryActionModifier()) }
}

private struct PrimaryActionModifier: ViewModifier {
    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26.0, *) {
                content.buttonStyle(.glassProminent)
            } else {
                content.buttonStyle(.borderedProminent)
            }
        }
        .tint(Theme.brandRed)
        .foregroundStyle(Theme.onBrand)
        .font(.headline)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
    }
}

private struct SecondaryActionModifier: ViewModifier {
    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26.0, *) {
                content.buttonStyle(.glass)
            } else {
                content.buttonStyle(.bordered)
            }
        }
        .tint(Theme.brandRed)
        .controlSize(.regular)
        .buttonBorderShape(.capsule)
    }
}

/// Makes a button label stretch to the full width.
struct FullWidthLabel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { content.frame(maxWidth: .infinity).padding(.vertical, 4) }
}

// MARK: - Surfaces

extension View {
    /// Floating action area: no extra panel on iOS 26 (the glass buttons carry it), material before.
    func floatingBar() -> some View { modifier(FloatingBarModifier()) }

    func cardSurface() -> some View { glassCard() }

    /// Flat system background in light mode; warm glow kept for dark mode.
    func festiveBackground() -> some View { modifier(FestiveBackground()) }
}

/// Soft festive mesh behind everything, so the glass surfaces have color to refract.
private struct FestiveBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background {
            FestiveMesh(dark: colorScheme == .dark).ignoresSafeArea()
        }
    }
}

struct FestiveMesh: View {
    let dark: Bool

    var body: some View {
        // Diagonal: red at the top-left corner fading to green at the bottom-right.
        let colors: [Color] = dark
            ? [Color(hex: 0x4A1E24), Color(hex: 0x3A1A1E), Color(hex: 0x2B2216),
               Color(hex: 0x3A1A1E), Color(hex: 0x211B1B), Color(hex: 0x1C2A22),
               Color(hex: 0x2B2216), Color(hex: 0x1C2A22), Color(hex: 0x1B2B23)]
            : [Color(hex: 0xEE8E9B), Color(hex: 0xF4BCC4), Color(hex: 0xF8E0C4),
               Color(hex: 0xF4BCC4), Color(hex: 0xF8DCCB), Color(hex: 0xBFE3CF),
               Color(hex: 0xF6D79E), Color(hex: 0xBFE3CF), Color(hex: 0x8FCFAE)]
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.55, 0.45], [1, 0.5], [0, 1], [0.5, 1], [1, 1]],
            colors: colors
        )
    }
}

extension View {
    /// Liquid Glass card on iOS 26+, frosted material before; opaque card with Reduce Transparency.
    func glassCard<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        modifier(GlassCardModifier(shape: shape, tint: tint))
    }

    func glassCard(cornerRadius: CGFloat = Theme.corner) -> some View {
        glassCard(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    /// Frosted background for rows of a grouped List.
    func glassRow() -> some View {
        listRowBackground(GlassRowBackground())
    }
}

private struct GlassCardModifier<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Theme.card, in: shape)
        } else if #available(iOS 26.0, *) {
            content.glassEffect(tint.map { .regular.tint($0) } ?? .regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

struct GlassRowBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if reduceTransparency {
            Theme.card
        } else {
            Rectangle().fill(.ultraThinMaterial)
        }
    }
}

private struct FloatingBarModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !reduceTransparency {
            GlassEffectContainer(spacing: 12) { content }
        } else {
            content
                .padding(12)
                .background(reduceTransparency ? AnyShapeStyle(Theme.card) : AnyShapeStyle(.regularMaterial),
                            in: .rect(cornerRadius: 28, style: .continuous))
        }
    }
}
