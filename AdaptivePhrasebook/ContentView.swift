import SwiftUI

struct ContentView: View {
    @Environment(APIKeyStore.self) private var apiKeyStore
    @State private var showSettings = false

    var body: some View {
        TabView {
            NavigationStack {
                Group {
                    if apiKeyStore.hasKey {
                        QueryView()
                    } else {
                        ContentUnavailableView {
                            Label("API Key Required", systemImage: "key")
                        } description: {
                            Text("Add your Gemini API key in Settings to get started.")
                        } actions: {
                            Button("Open Settings") { showSettings = true }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                }
                .navigationTitle("Translate")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSettings = true } label: {
                            Image(systemName: "gear")
                        }
                    }
                }
            }
            .tabItem { Label("Translate", systemImage: "character.bubble") }

            NavigationStack {
                HistoryView()
            }
            .tabItem { Label("History", systemImage: "clock") }

            NavigationStack {
                ConceptsView()
            }
            .tabItem { Label("Concepts", systemImage: "brain") }
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(APIKeyStore())
        .modelContainer(for: [PhraseEntry.self, Concept.self], inMemory: true)
}
