import SwiftUI
import SwiftData

struct ConceptsView: View {
    @Query(sort: \Concept.label) private var concepts: [Concept]

    var body: some View {
        List(concepts) { concept in
            VStack(alignment: .leading, spacing: 4) {
                Text(concept.label)
                    .font(.body)
                HStack(spacing: 12) {
                    Text("First seen \(concept.firstSeen.formatted(date: .abbreviated, time: .omitted))")
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text("\(concept.encounterCount) \(concept.encounterCount == 1 ? "encounter" : "encounters")")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        }
        .navigationTitle("Concepts")
    }
}

#Preview {
    NavigationStack {
        ConceptsView()
    }
    .modelContainer(for: [PhraseEntry.self, Concept.self], inMemory: true)
}
