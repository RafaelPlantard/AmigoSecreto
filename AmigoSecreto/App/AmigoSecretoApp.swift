import SwiftData
import SwiftUI

@main
struct AmigoSecretoApp: App {
    let container: ModelContainer

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let inMemory = arguments.contains("-inMemoryStore")
        do {
            container = try ModelContainer(
                for: GiftGroup.self, Participant.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
            )
        } catch {
            fatalError("Could not open the SwiftData store: \(error)")
        }
        if arguments.contains("-seedSampleData") {
            let context = container.mainContext
            if (try? context.fetchCount(FetchDescriptor<GiftGroup>())) == 0 {
                PreviewData.seed(context)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            GroupsListView()
                .tint(Theme.brandRed)
        }
        .modelContainer(container)
    }
}
