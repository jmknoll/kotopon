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

    func testInsertNewConcept() throws {
        try store.upsert(labels: ["て-form"])
        let all = try store.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].label, "て-form")
        XCTAssertEqual(all[0].encounterCount, 1)
    }

    func testExistingConceptIsUpdatedNotDuplicated() throws {
        try store.upsert(labels: ["て-form"])
        try store.upsert(labels: ["て-form"])
        let all = try store.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].encounterCount, 2)
    }

    func testLastSeenIsUpdatedOnUpsert() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)
        try store.upsert(labels: ["particle は"], at: t1)
        try store.upsert(labels: ["particle は"], at: t2)
        let concept = try XCTUnwrap(try store.fetchAll().first)
        XCTAssertEqual(concept.firstSeen, t1)
        XCTAssertEqual(concept.lastSeen, t2)
    }

    func testMixedNewAndExistingConcepts() throws {
        try store.upsert(labels: ["て-form", "polite present"])
        try store.upsert(labels: ["て-form", "past tense"])
        let all = try store.fetchAll()
        XCTAssertEqual(all.count, 3)
        let teForm = try XCTUnwrap(all.first { $0.label == "て-form" })
        XCTAssertEqual(teForm.encounterCount, 2)
        let polite = try XCTUnwrap(all.first { $0.label == "polite present" })
        XCTAssertEqual(polite.encounterCount, 1)
    }

    func testEmptyAndWhitespaceLabelsAreIgnored() throws {
        try store.upsert(labels: ["", "   ", "て-form"])
        let all = try store.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].label, "て-form")
    }

    func testFetchAllSortedByLastSeenDescending() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)
        let t3 = Date(timeIntervalSince1970: 3_000)
        try store.upsert(labels: ["A"], at: t1)
        try store.upsert(labels: ["B"], at: t3)
        try store.upsert(labels: ["C"], at: t2)
        let labels = try store.fetchAll().map(\.label)
        XCTAssertEqual(labels, ["B", "C", "A"])
    }
}
