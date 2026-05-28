import SwiftUI

struct ContentView: View {
    @Environment(APIKeyStore.self) private var apiKeyStore
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if apiKeyStore.hasKey {
                    Text("Query screen coming soon.")
                        .foregroundStyle(.secondary)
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
            .navigationTitle("Adaptive Phrasebook")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(APIKeyStore())
}
