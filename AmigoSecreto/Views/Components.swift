import SwiftUI

struct AvatarView: View {
    let participant: Participant
    var size: CGFloat = 40

    var body: some View {
        Text(participant.initials)
            .font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: .circle)
            .accessibilityHidden(true)
    }

    /// Stable per person: derived from the creation timestamp, so renaming keeps the color.
    private var color: Color {
        let seed = UInt64(bitPattern: Int64(participant.createdAt.timeIntervalSinceReferenceDate * 1000))
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in withUnsafeBytes(of: seed, Array.init) {
            hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        return Theme.avatarPalette[Int(hash % UInt64(Theme.avatarPalette.count))]
    }
}

/// One dot per participant, filled gold as names are drawn.
struct ProgressDots: View {
    let total: Int
    let drawn: Int

    var body: some View {
        if total <= 24 {
            HStack(spacing: 6) {
                ForEach(0..<total, id: \.self) { index in
                    Circle()
                        .fill(index < drawn ? Theme.gold : Theme.separator)
                        .frame(width: 10, height: 10)
                        .scaleEffect(index == drawn - 1 ? 1.25 : 1)
                        .animation(.spring(response: 0.35, dampingFraction: 0.55), value: drawn)
                }
            }
            .accessibilityHidden(true)
        } else {
            ProgressView(value: Double(drawn), total: Double(max(total, 1)))
                .tint(Theme.pine)
                .accessibilityHidden(true)
        }
    }
}

struct EmptyStateView<Actions: View>: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.brandRed)
                .frame(width: 104, height: 104)
                .background(Theme.card, in: .circle)
                .overlay(Circle().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 3))
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "sparkle")
                        .font(.title3)
                        .foregroundStyle(Theme.gold)
                        .offset(x: 6, y: -6)
                }
            Text(title)
                .font(.title2.weight(.bold))
                .fontDesign(.rounded)
                .foregroundStyle(Theme.pine)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
            actions()
                .padding(.top, 8)
        }
        .padding(32)
        .frame(maxWidth: 420)
    }
}

/// Confetti burst drawn with Canvas, plays once.
struct ConfettiView: View {
    private struct Fleck {
        let x: Double, delay: Double, speed: Double, drift: Double, spin: Double, size: Double, color: Color, round: Bool
    }

    private let start = Date.now
    private let duration = 1.8
    private let flecks: [Fleck] = {
        var rng = SystemRandomNumberGenerator()
        let colors = [Theme.brandRed, Theme.pine, Theme.gold]
        return (0..<48).map { index in
            Fleck(
                x: .random(in: 0...1, using: &rng),
                delay: .random(in: 0...0.25, using: &rng),
                speed: .random(in: 220...420, using: &rng),
                drift: .random(in: -40...40, using: &rng),
                spin: .random(in: -6...6, using: &rng),
                size: .random(in: 5...9, using: &rng),
                color: colors[index % colors.count],
                round: index.isMultiple(of: 3)
            )
        }
    }()

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                for fleck in flecks {
                    let t = max(0, elapsed - fleck.delay)
                    guard t < duration else { continue }
                    let progress = t / duration
                    let y = -20 + fleck.speed * t + 160 * t * t
                    let x = fleck.x * size.width + fleck.drift * t
                    var local = context
                    local.opacity = progress > 0.75 ? (1 - progress) / 0.25 : 1
                    local.translateBy(x: x, y: y)
                    local.rotate(by: .radians(fleck.spin * t))
                    let rect = CGRect(x: -fleck.size / 2, y: -fleck.size, width: fleck.size, height: fleck.size * 1.6)
                    let path = fleck.round ? Path(ellipseIn: rect.insetBy(dx: 0, dy: fleck.size * 0.3)) : Path(rect)
                    local.fill(path, with: .color(fleck.color))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
