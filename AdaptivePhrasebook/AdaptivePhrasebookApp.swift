import SwiftUI
import SwiftData

@main
struct AdaptivePhrasebookApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [PhraseEntry.self, Concept.self])
    }
}
