import SwiftUI
import UIKit

enum Theme {
    static let brandRed = Color(light: 0xA52D3A, dark: 0xFF9AA1)
    static let pine = Color(light: 0x215843, dark: 0x98D9B6)
    static let gold = Color(light: 0x815810, dark: 0xFFD277)
    static let cream = Color(light: 0xFFF7EB, dark: 0x211B1B)
    static let card = Color(light: 0xFFFFFF, dark: 0x302625)
    static let ink = Color(light: 0x352521, dark: 0xFFF4E4)
    static let inkSoft = Color(light: 0x6B5D50, dark: 0xD8CCC0)
    static let separator = Color(light: 0xEADCCB, dark: 0x4B4038)

    /// Solid avatar fills, all readable with white initials.
    static let avatarPalette: [Color] = [
        Color(hex: 0xA52D3A), Color(hex: 0x215843), Color(hex: 0x8A4B00),
        Color(hex: 0x5B477A), Color(hex: 0x0E6475), Color(hex: 0x9D174D),
    ]

    static let groupEmojis = ["🎄", "🎁", "⭐", "🔔", "🍰", "🥂", "🧦", "🎶", "❄️", "🏢", "⛪", "🏖️"]

    static let margin: CGFloat = 20
    static let corner: CGFloat = 24
    static let buttonHeight: CGFloat = 56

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
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .fontDesign(.rounded)
            .foregroundStyle(Theme.card)
            .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
            .padding(.horizontal, 16)
            .background(isEnabled ? Theme.brandRed : Theme.inkSoft.opacity(0.45), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .fontDesign(.rounded)
            .foregroundStyle(Theme.pine)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Theme.card, in: .capsule)
            .overlay(Capsule().strokeBorder(Theme.separator))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var festive: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var festiveSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

// MARK: - Surfaces

extension View {
    /// Liquid Glass on iOS 26+, material before, opaque when Reduce Transparency is on.
    func floatingBar() -> some View { modifier(FloatingBarModifier()) }

    func cardSurface() -> some View {
        background(Theme.card, in: .rect(cornerRadius: Theme.corner))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.separator.opacity(0.7)))
    }

    func festiveBackground() -> some View {
        background {
            ZStack {
                Theme.cream
                RadialGradient(colors: [Theme.gold.opacity(0.10), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
                RadialGradient(colors: [Theme.pine.opacity(0.08), .clear], center: .bottomLeading, startRadius: 0, endRadius: 420)
            }
            .ignoresSafeArea()
        }
    }
}

private struct FloatingBarModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 32, style: .continuous)
        if reduceTransparency {
            content.background(Theme.card, in: shape)
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.regularMaterial, in: shape)
        }
    }
}
