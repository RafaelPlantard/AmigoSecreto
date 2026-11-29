import Foundation
import SwiftData

@Model
final class Participant {
    var name: String
    var createdAt: Date
    /// 1-based position in the draw, nil while still in the pool.
    var drawPosition: Int?
    var drawnAt: Date?
    var group: GiftGroup?

    init(name: String, createdAt: Date = .now) {
        self.name = name
        self.createdAt = createdAt
    }
}

extension Participant {
    static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Up to two initials for the avatar circle.
    var initials: String {
        let words = name.split(separator: " ").prefix(2)
        let letters = words.compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "?" : letters.joined()
    }
}
