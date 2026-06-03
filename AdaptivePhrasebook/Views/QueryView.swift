import SwiftUI
import SwiftData

struct QueryView: View {
    @Environment(APIKeyStore.self) private var apiKeyStore
    @Environment(\.modelContext) private var modelContext

    @State private var query: String = ""
    @State private var viewState: ViewState = .idle

    private let assembler = PromptAssembler()
    private let client = GeminiClient()

    private enum ViewState {
        case idle
        case loading
        case success(String)
        case error(String)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                queryInputRow
                resultArea
            }
            .padding()
        }
        .navigationTitle("Translate")
        .navigationBarTitleDisplayMode(.large)
    }

    private var queryInputRow: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Enter an English phrase…", text: $query, axis: .vertical)
                .lineLimit(1...4)
                .disabled(isLoading)
                .submitLabel(.go)
                .onSubmit(submit)

            Button(action: submit) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var resultArea: some View {
        switch viewState {
        case .idle:
            EmptyView()
        case .loading:
            HStack {
                Spacer()
                ProgressView()
                Spacer()
            }
            .padding()
        case .success(let rawText):
            Text(rawText)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        case .error(let message):
            Label(message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var isLoading: Bool {
        if case .loading = viewState { return true }
        return false
    }

    private func submit() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        guard let apiKey = (try? apiKeyStore.currentKey()) ?? nil else {
            viewState = .error("No API key set. Add your Gemini API key in Settings.")
            return
        }
        viewState = .loading
        Task {
            do {
                let conceptLabels = (try? ConceptStore(context: modelContext).allLabels()) ?? []
                let prompt = assembler.assemble(query: trimmed, concepts: conceptLabels)
                let response: TranslationResponse = try await client.generate(
                    apiKey: apiKey,
                    system: prompt.system,
                    user: prompt.user,
                    schema: PromptAssembler.responseSchema
                )
                let encoder = JSONEncoder()
                encoder.outputFormatting = .prettyPrinted
                let raw = (try? String(data: encoder.encode(response), encoding: .utf8)) ?? "\(response)"
                viewState = .success(raw)
            } catch {
                viewState = .error(error.localizedDescription)
            }
        }
    }
}

#Preview("With key") {
    NavigationStack {
        QueryView()
    }
    .environment(APIKeyStore())
}

#Preview("Loading") {
    NavigationStack {
        QueryView()
    }
    .environment(APIKeyStore())
}
