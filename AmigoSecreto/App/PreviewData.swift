import Foundation
import SwiftData

/// Sample data for SwiftUI previews and the `-seedSampleData` launch argument.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let container = try! ModelContainer(
            for: GiftGroup.self, Participant.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        seed(container.mainContext)
        return container
    }()

    static var familyGroup: GiftGroup {
        let groups = (try? container.mainContext.fetch(FetchDescriptor<GiftGroup>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        return groups.first!
    }

    static func seed(_ context: ModelContext) {
        let family = GiftGroup(name: "Natal da Família 2026", emoji: "🎄", createdAt: .now.addingTimeInterval(-60))
        context.insert(family)
        for (index, name) in ["Vovó Lúcia", "Tio Paulo", "Beatriz", "Gabriel", "Helena", "Miguel", "Maria das Graças", "João"].enumerated() {
            family.participants.append(Participant(name: name, createdAt: .now.addingTimeInterval(Double(index))))
        }
        var rng = SeededGenerator(seed: 2026)
        family.drawNext(using: &rng)
        family.drawNext(using: &rng)
        family.drawNext(using: &rng)

        let work = GiftGroup(name: "Firma", emoji: "🏢")
        context.insert(work)
        for (index, name) in ["Alice", "Bruno", "Carla", "Diego"].enumerated() {
            work.participants.append(Participant(name: name, createdAt: .now.addingTimeInterval(Double(index))))
        }
        try? context.save()
    }
}
