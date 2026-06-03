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
        try store.upsert(labels: ["te-form", "polite present tense"])
        let labels = try store.allLabels()
        XCTAssertEqual(Set(labels), ["te-form", "polite present tense"])
    }

    func testUpsertUpdatesExistingConcept() throws {
        let first = Date(timeIntervalSinceReferenceDate: 0)
        let second = Date(timeIntervalSinceReferenceDate: 1000)

        try store.upsert(labels: ["te-form"], at: first)
        try store.upsert(labels: ["te-form"], at: second)

        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 1)
        XCTAssertEqual(concepts[0].encounterCount, 2)
        XCTAssertEqual(concepts[0].firstSeen, first)
        XCTAssertEqual(concepts[0].lastSeen, second)
    }

    func testUpsertDeduplicatesWithinBatch() throws {
        try store.upsert(labels: ["te-form", "te-form", "polite present tense"])
        let concepts = try store.fetchAll()
        let teForms = concepts.filter { $0.label == "te-form" }
        XCTAssertEqual(teForms.count, 1)
    }

    func testFetchAllReturnsAllConcepts() throws {
        try store.upsert(labels: ["te-form", "particles", "keigo"])
        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 3)
    }

    func testAllLabelsReturnsEmptyWhenNoConceptsStored() throws {
        let labels = try store.allLabels()
        XCTAssertTrue(labels.isEmpty)
    }

    func testUpsertMixedNewAndExisting() throws {
        try store.upsert(labels: ["te-form"])
        try store.upsert(labels: ["te-form", "keigo"])

        let concepts = try store.fetchAll()
        XCTAssertEqual(concepts.count, 2)

        let teForm = concepts.first { $0.label == "te-form" }!
        XCTAssertEqual(teForm.encounterCount, 2)

        let keigo = concepts.first { $0.label == "keigo" }!
        XCTAssertEqual(keigo.encounterCount, 1)
    }
}
