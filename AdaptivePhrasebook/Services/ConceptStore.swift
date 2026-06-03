import SwiftData
import Foundation

@MainActor
final class ConceptStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchAll() throws -> [Concept] {
        let descriptor = FetchDescriptor<Concept>(
            sortBy: [SortDescriptor(\.lastSeen, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func upsert(labels: [String], at date: Date = .now) throws {
        let existing = try fetchAll()
        let byLabel = Dictionary(uniqueKeysWithValues: existing.map { ($0.label, $0) })

        for label in labels where !label.trimmingCharacters(in: .whitespaces).isEmpty {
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
