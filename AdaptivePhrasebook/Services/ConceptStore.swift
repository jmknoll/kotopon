import SwiftData
import Foundation

struct ConceptStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchAll() throws -> [Concept] {
        try context.fetch(FetchDescriptor<Concept>(sortBy: [SortDescriptor(\.firstSeen)]))
    }

    func allLabels() throws -> [String] {
        try fetchAll().map(\.label)
    }

    func upsert(concepts: [TranslationResponse.ConceptEntry], at date: Date = .now) throws {
        let existing = try context.fetch(FetchDescriptor<Concept>())
        let byLabel = Dictionary(uniqueKeysWithValues: existing.map { ($0.label, $0) })

        for entry in concepts {
            if let concept = byLabel[entry.label] {
                concept.lastSeen = date
                concept.encounterCount += 1
            } else {
                context.insert(Concept(
                    label: entry.label,
                    firstSeen: date,
                    explanation: entry.explanation,
                    exampleSentence: entry.exampleSentence
                ))
            }
        }

        try context.save()
    }
}
