import SwiftUI
import SwiftData

struct ConceptsView: View {
    @Query(sort: \Concept.label) private var concepts: [Concept]

    var body: some View {
        List(concepts) { concept in
            NavigationLink {
                ConceptDetailView(concept: concept)
            } label: {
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
        }
        .navigationTitle("Concepts")
    }
}

// MARK: - Detail view

struct ConceptDetailView: View {
    let concept: Concept

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if !concept.explanation.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Explanation")
                            .font(.headline)
                        Text(concept.explanation)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !concept.exampleSentence.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Example")
                            .font(.headline)
                        Text(concept.exampleSentence)
                            .font(.title3)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Stats")
                        .font(.headline)
                    Text("First seen \(concept.firstSeen.formatted(date: .long, time: .omitted))")
                    Text("\(concept.encounterCount) \(concept.encounterCount == 1 ? "encounter" : "encounters")")
                }
                .foregroundStyle(.secondary)
                .font(.subheadline)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(concept.label)
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Previews

#Preview("List") {
    NavigationStack {
        ConceptsView()
    }
    .modelContainer(for: [PhraseEntry.self, Concept.self], inMemory: true)
}

#Preview("Detail") {
    let concept = Concept(
        label: "masu form",
        explanation: "The masu form is the polite non-past form of a verb. It is used in formal speech and writing.",
        exampleSentence: "毎日日本語を勉強します。"
    )
    NavigationStack {
        ConceptDetailView(concept: concept)
    }
}
