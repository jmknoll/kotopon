import SwiftUI

struct SettingsView: View {
    @Environment(APIKeyStore.self) private var apiKeyStore
    @Environment(\.dismiss) private var dismiss

    @State private var keyInput: String = ""
    @State private var feedback: Feedback?

    enum Feedback: Equatable {
        case saved, cleared, error(String)

        var message: String {
            switch self {
            case .saved:          return "API key saved."
            case .cleared:        return "API key cleared."
            case .error(let msg): return msg
            }
        }

        var isError: Bool {
            if case .error = self { return true }
            return false
        }
    }

    var body: some View {
        Form {
            Section {
                TextField("Paste your Gemini API key", text: $keyInput)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .font(.system(.body, design: .monospaced))
            } header: {
                Text("Gemini API Key")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if apiKeyStore.hasKey && keyInput.isEmpty {
                        Text("A key is currently stored.")
                            .foregroundStyle(.secondary)
                    }
                    if let feedback {
                        Text(feedback.message)
                            .foregroundStyle(feedback.isError ? Color.red : Color.secondary)
                    }
                }
            }

            Section {
                Button("Save Key") { saveKey() }
                    .disabled(keyInput.trimmingCharacters(in: .whitespaces).isEmpty)

                Button("Clear Key", role: .destructive) { clearKey() }
                    .disabled(!apiKeyStore.hasKey)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private func saveKey() {
        let trimmed = keyInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        do {
            try apiKeyStore.save(trimmed)
            keyInput = ""
            feedback = .saved
        } catch {
            feedback = .error("Could not save key: \(error.localizedDescription)")
        }
    }

    private func clearKey() {
        do {
            try apiKeyStore.clear()
            keyInput = ""
            feedback = .cleared
        } catch {
            feedback = .error("Could not clear key: \(error.localizedDescription)")
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(APIKeyStore())
}
