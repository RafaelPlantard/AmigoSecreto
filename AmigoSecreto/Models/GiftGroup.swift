import Foundation
import SwiftData

/// A Secret Santa group, e.g. "Natal da Família 2026".
@Model
final class GiftGroup {
    var name: String
    var emoji: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Participant.group)
    var participants: [Participant] = []

    init(name: String, emoji: String = "🎁", createdAt: Date = .now) {
        self.name = name
        self.emoji = emoji
        self.createdAt = createdAt
    }
}

extension GiftGroup {
    /// Participants sorted by the order they were added.
    var sortedParticipants: [Participant] {
        participants.sorted { $0.createdAt < $1.createdAt }
    }

    /// Already drawn participants, in draw order.
    var drawnParticipants: [Participant] {
        participants
            .filter { $0.drawPosition != nil }
            .sorted { ($0.drawPosition ?? 0) < ($1.drawPosition ?? 0) }
    }

    var remainingParticipants: [Participant] {
        participants.filter { $0.drawPosition == nil }
    }

    var drawnCount: Int { participants.count { $0.drawPosition != nil } }

    var canDraw: Bool { participants.count >= 2 }

    var hasStartedDraw: Bool { drawnCount > 0 }

    var isDrawFinished: Bool { canDraw && remainingParticipants.isEmpty }

    /// True when `name` (trimmed, case and accent insensitive) is already in the group.
    func contains(name: String, excluding: Participant? = nil) -> Bool {
        let key = Participant.normalized(name)
        return participants.contains { $0 !== excluding && Participant.normalized($0.name) == key }
    }

    /// Draws a random remaining participant and gives them the next position.
    @discardableResult
    func drawNext<G: RandomNumberGenerator>(using generator: inout G, at date: Date = .now) -> Participant? {
        guard let picked = DrawEngine.pick(from: remainingParticipants, using: &generator) else { return nil }
        picked.drawPosition = drawnCount + 1
        picked.drawnAt = date
        return picked
    }

    @discardableResult
    func drawNext() -> Participant? {
        var generator = SystemRandomNumberGenerator()
        return drawNext(using: &generator)
    }

    /// Puts the last drawn participant back in the pool.
    @discardableResult
    func undoLastDraw() -> Participant? {
        guard let last = drawnParticipants.last else { return nil }
        last.drawPosition = nil
        last.drawnAt = nil
        return last
    }

    func restartDraw() {
        for participant in participants {
            participant.drawPosition = nil
            participant.drawnAt = nil
        }
    }

    /// Plain text of the draw order, for sharing.
    var shareText: String {
        let lines = drawnParticipants.map { "\($0.drawPosition ?? 0). \($0.name)" }
        let title = String(localized: "\(emoji) \(name): ordem do sorteio")
        return ([title, ""] + lines).joined(separator: "\n")
    }
}
