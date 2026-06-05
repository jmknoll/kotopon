import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \PhraseEntry.timestamp, order: .reverse) private var entries: [PhraseEntry]

    var body: some View {
        List(entries) { entry in
            NavigationLink {
                ScrollView {
                    ResultView(entry: entry)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .navigationTitle(entry.query)
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.query)
                        .font(.body)
                    Text(entry.translations.first ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(entry.timestamp, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 2)
            }
        }
        .navigationTitle("History")
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(for: [PhraseEntry.self, Concept.self], inMemory: true)
}
