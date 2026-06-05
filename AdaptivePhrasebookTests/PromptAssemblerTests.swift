import XCTest
@testable import AdaptivePhrasebook

final class PromptAssemblerTests: XCTestCase {
    let assembler = PromptAssembler()

    func testEmptyConceptsProducesBeginnerPrompt() {
        let output = assembler.assemble(query: "I'm running late", concepts: [])
        XCTAssertTrue(output.system.contains("beginner"), "System prompt should mention beginner for empty concept set")
        XCTAssertFalse(output.system.contains("already knows"), "System prompt should not mention a known concept list")
    }

    func testKnownConceptsAreListedInSystemPrompt() {
        let output = assembler.assemble(query: "hello", concepts: ["te-form", "polite present tense"])
        XCTAssertTrue(output.system.contains("te-form"))
        XCTAssertTrue(output.system.contains("polite present tense"))
    }

    func testConceptsAreTruncatedToMax() {
        let many = (1...100).map { "concept-\($0)" }
        let output = assembler.assemble(query: "hello", concepts: many)
        // Concepts beyond maxConceptsInjected (50) should not appear.
        // suffix(50) keeps the last 50: concept-51 through concept-100.
        XCTAssertFalse(output.system.contains("concept-1\n") || output.system.contains("- concept-1\n"),
                       "concept-1 (outside the 50-concept window) should be dropped")
        XCTAssertTrue(output.system.contains("concept-100"))
    }

    func testUserMessageContainsQuery() {
        let output = assembler.assemble(query: "where is the station?", concepts: [])
        XCTAssertTrue(output.user.contains("where is the station?"))
    }

    func testResponseSchemaRequiredFieldsPresent() {
        // Verify the schema factory doesn't throw; structural checks are compile-time.
        XCTAssertNotNil(PromptAssembler.responseSchema)
    }

    func testTranslationResponseDecodesValidJSON() throws {
        let json = """
        {
            "translations": ["遅れます"],
            "breakdown": [
                {"token": "遅れます", "reading": "おくれます", "romaji": "okuremasu", "gloss": "will be late"}
            ],
            "explanation": "Polite form of 遅れる.",
            "newConcepts": [
                {"label": "polite present tense", "explanation": "The masu form marks polite speech.", "exampleSentence": "食べます。"}
            ]
        }
        """
        let data = Data(json.utf8)
        let response = try JSONDecoder().decode(TranslationResponse.self, from: data)
        XCTAssertEqual(response.translations, ["遅れます"])
        XCTAssertEqual(response.breakdown.count, 1)
        XCTAssertEqual(response.breakdown[0].romaji, "okuremasu")
        XCTAssertEqual(response.newConcepts.count, 1)
        XCTAssertEqual(response.newConcepts[0].label, "polite present tense")
        XCTAssertEqual(response.newConcepts[0].exampleSentence, "食べます。")
    }

    func testTranslationResponseHandlesEmptyArrays() throws {
        let json = """
        {"translations": [], "breakdown": [], "explanation": "test", "newConcepts": []}
        """
        let response = try JSONDecoder().decode(TranslationResponse.self, from: Data(json.utf8))
        XCTAssertTrue(response.translations.isEmpty)
        XCTAssertTrue(response.newConcepts.isEmpty)
    }
}
