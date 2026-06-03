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

    func upsert(labels: [String], at date: Date = .now) throws {
        let existing = try context.fetch(FetchDescriptor<Concept>())
        let byLabel = Dictionary(uniqueKeysWithValues: existing.map { ($0.label, $0) })

        for label in labels {
            if let concept = byLabel[label] {
                concept.lastSeen = date
                concept.encounterCount += 1
            } else {
                context.insert(Concept(label: label, firstSeen: date))
            }
        }

        try context.save()
    }
}
