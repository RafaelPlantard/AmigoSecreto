import Foundation
import SwiftData
import Testing
@testable import AmigoSecreto

@MainActor
struct DrawTests {
    let container: ModelContainer
    let group: GiftGroup

    init() throws {
        container = try ModelContainer(
            for: GiftGroup.self, Participant.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        group = GiftGroup(name: "Natal")
        container.mainContext.insert(group)
        for (index, name) in ["Ana", "Bruno", "Carla", "Davi", "Eva"].enumerated() {
            let participant = Participant(name: name, createdAt: Date(timeIntervalSince1970: Double(index)))
            group.participants.append(participant)
        }
    }

    @Test func drawsEveryoneOnceWithSequentialPositions() {
        var rng = SeededGenerator(seed: 42)
        var drawn: [String] = []
        while let next = group.drawNext(using: &rng) { drawn.append(next.name) }

        #expect(drawn.count == 5)
        #expect(Set(drawn).count == 5)
        #expect(group.drawnParticipants.map(\.drawPosition) == [1, 2, 3, 4, 5])
        #expect(group.isDrawFinished)
        #expect(group.drawNext(using: &rng) == nil)
    }

    @Test func sameSeedGivesSameOrder() {
        func order(seed: UInt64) -> [String] {
            group.restartDraw()
            var rng = SeededGenerator(seed: seed)
            while group.drawNext(using: &rng) != nil {}
            return group.drawnParticipants.map(\.name)
        }
        #expect(order(seed: 7) == order(seed: 7))
    }

    @Test func undoPutsLastBackInPool() {
        var rng = SeededGenerator(seed: 1)
        group.drawNext(using: &rng)
        let second = group.drawNext(using: &rng)

        let undone = group.undoLastDraw()

        #expect(undone === second)
        #expect(group.drawnCount == 1)
        #expect(group.remainingParticipants.count == 4)
        #expect(group.drawNext(using: &rng)?.drawPosition == 2)
    }

    @Test func restartClearsDraw() {
        var rng = SeededGenerator(seed: 3)
        group.drawNext(using: &rng)
        group.drawNext(using: &rng)
        group.restartDraw()

        #expect(group.drawnCount == 0)
        #expect(!group.hasStartedDraw)
    }

    @Test func needsAtLeastTwoToDraw() {
        let solo = GiftGroup(name: "Solo")
        container.mainContext.insert(solo)
        solo.participants.append(Participant(name: "Ana"))
        #expect(!solo.canDraw)
        #expect(!solo.isDrawFinished)
    }

    @Test func duplicateNamesIgnoreCaseAccentsAndSpaces() {
        #expect(group.contains(name: "  ana "))
        #expect(group.contains(name: "EVA"))
        #expect(!group.contains(name: "Fábio"))
        let carla = group.participants.first { $0.name == "Carla" }
        #expect(!group.contains(name: "carla", excluding: carla))
    }

    @Test func initialsAndShareText() {
        #expect(Participant(name: "maria clara souza").initials == "MC")
        #expect(Participant(name: " ").initials == "?")
        var rng = SeededGenerator(seed: 9)
        group.drawNext(using: &rng)
        #expect(group.shareText.contains("1. "))
    }

    @Test func persistsAcrossContexts() throws {
        try container.mainContext.save()
        let other = ModelContext(container)
        let groups = try other.fetch(FetchDescriptor<GiftGroup>())
        #expect(groups.first?.participants.count == 5)
    }
}
