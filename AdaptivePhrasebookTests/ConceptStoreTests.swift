import XCTest
import SwiftData
@testable import AdaptivePhrasebook

@MainActor
final class ConceptStoreTests: XCTestCase {
    var container: ModelContainer!
    var store: ConceptStore!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Concept.self, configurations: config)
        store = ConceptStore(context: ModelContext(container))
    }

    override func tearDown() async throws {
        container = nil
        store = nil
    }

    func testUpsertInsertsNewConcepts() throws {
        try store.upsert(concepts: [entry("te-form"), entry("polite present tense")])
        let labels = try store.allLabels()
        XCTAssertEqual(Set(labels), ["te-form", "polite present tense"])
    }

    func testUpsertUpdatesExistingConcept() throws {
        let first = Date(timeIntervalSinceReferenceDate: 0)
        let second = Date(timeIntervalSinceReferenceDate: 1000)

        try store.upsert(concepts: [entry("te-form")], at: first)
        try store.upsert(concepts: [entry("te-form")], at: second)

        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 1)
        XCTAssertEqual(concepts[0].encounterCount, 2)
        XCTAssertEqual(concepts[0].firstSeen, first)
        XCTAssertEqual(concepts[0].lastSeen, second)
    }

    func testUpsertDeduplicatesWithinBatch() throws {
        try store.upsert(concepts: [entry("te-form"), entry("te-form"), entry("polite present tense")])
        let concepts = try store.fetchAll()
        let teForms = concepts.filter { $0.label == "te-form" }
        XCTAssertEqual(teForms.count, 1)
    }

    func testFetchAllReturnsAllConcepts() throws {
        try store.upsert(concepts: [entry("te-form"), entry("particles"), entry("keigo")])
        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 3)
    }

    func testAllLabelsReturnsEmptyWhenNoConceptsStored() throws {
        let labels = try store.allLabels()
        XCTAssertTrue(labels.isEmpty)
    }

    func testUpsertMixedNewAndExisting() throws {
        try store.upsert(concepts: [entry("te-form")])
        try store.upsert(concepts: [entry("te-form"), entry("keigo")])

        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 2)

        let teForm = concepts.first { $0.label == "te-form" }!
        XCTAssertEqual(teForm.encounterCount, 2)

        let keigo = concepts.first { $0.label == "keigo" }!
        XCTAssertEqual(keigo.encounterCount, 1)
    }

    func testUpsertStoresExplanationAndExample() throws {
        let concept = TranslationResponse.ConceptEntry(
            label: "masu form",
            explanation: "Polite verb ending.",
            exampleSentence: "食べます。"
        )
        try store.upsert(concepts: [concept])
        let stored = try store.fetchAll().first!
        XCTAssertEqual(stored.explanation, "Polite verb ending.")
        XCTAssertEqual(stored.exampleSentence, "食べます。")
    }
}

private func entry(_ label: String) -> TranslationResponse.ConceptEntry {
    TranslationResponse.ConceptEntry(label: label, explanation: "", exampleSentence: "")
}
