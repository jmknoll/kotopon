import SwiftUI
import SwiftData

@main
struct AdaptivePhrasebookApp: App {
    @State private var apiKeyStore = APIKeyStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(apiKeyStore)
        }
        .modelContainer(for: [PhraseEntry.self, Concept.self])
    }
}
