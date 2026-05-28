import XCTest
import SwiftData
@testable import AdaptivePhrasebook

@MainActor
final class PersistenceTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: PhraseEntry.self, Concept.self, configurations: config)
        context = ModelContext(container)
    }

    override func tearDown() async throws {
        container = nil
        context = nil
    }

    func testPhraseEntryRoundTrip() throws {
        let breakdown = [
            BreakdownItem(token: "遅れます", reading: "おくれます", romaji: "okuremasu", gloss: "will be late"),
        ]
        let entry = PhraseEntry(
            query: "I'm running late",
            translations: ["遅れます"],
            breakdown: breakdown,
            explanation: "Polite form of 遅れる (to be late)."
        )
        context.insert(entry)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<PhraseEntry>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched[0].query, "I'm running late")
        XCTAssertEqual(fetched[0].translations, ["遅れます"])
        XCTAssertEqual(fetched[0].breakdown.count, 1)
        XCTAssertEqual(fetched[0].breakdown[0].token, "遅れます")
        XCTAssertEqual(fetched[0].breakdown[0].reading, "おくれます")
        XCTAssertEqual(fetched[0].breakdown[0].gloss, "will be late")
        XCTAssertNil(fetched[0].rawResponse)
    }

    func testConceptRoundTrip() throws {
        let concept = Concept(label: "polite present tense")
        context.insert(concept)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Concept>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched[0].label, "polite present tense")
        XCTAssertEqual(fetched[0].encounterCount, 1)
        XCTAssertEqual(fetched[0].firstSeen, fetched[0].lastSeen)
    }

    func testConceptUniqueLabelConstraintSilentlyMerges() throws {
        // SwiftData merges duplicate unique-attribute inserts rather than throwing.
        // ConceptStore must not rely on a thrown error to detect duplicates;
        // it must check for an existing label before inserting.
        context.insert(Concept(label: "te-form"))
        try context.save()

        context.insert(Concept(label: "te-form"))
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Concept>())
        XCTAssertEqual(fetched.filter { $0.label == "te-form" }.count, 1)
    }

    func testPhraseEntryDelete() throws {
        context.insert(PhraseEntry(query: "hello"))
        context.insert(PhraseEntry(query: "goodbye"))
        try context.save()

        var all = try context.fetch(FetchDescriptor<PhraseEntry>())
        XCTAssertEqual(all.count, 2)

        context.delete(all[0])
        try context.save()

        all = try context.fetch(FetchDescriptor<PhraseEntry>())
        XCTAssertEqual(all.count, 1)
    }
}
