import XCTest
@testable import AdaptivePhrasebook

final class PromptAssemblerTests: XCTestCase {

    func testAssembleReturnsNonEmptySystemAndUserContainingQuery() {
        let (system, user, _) = PromptAssembler.assemble(query: "I'm running late", knownConcepts: [])
        XCTAssertFalse(system.isEmpty)
        XCTAssertTrue(user.contains("I'm running late"))
    }

    func testUserMessageContainsConceptLabels() {
        let (_, user, _) = PromptAssembler.assemble(
            query: "Where is the train station?",
            knownConcepts: ["て-form", "particle は"]
        )
        XCTAssertTrue(user.contains("て-form"))
        XCTAssertTrue(user.contains("particle は"))
    }

    func testEmptyConceptSetIndicatesBeginner() {
        let (_, user, _) = PromptAssembler.assemble(query: "Hello", knownConcepts: [])
        // Must signal beginner status with count of 0 and descriptive text
        XCTAssertTrue(user.contains("(0)"))
        XCTAssertTrue(user.contains("beginner") || user.contains("none"))
    }

    func testConceptCountAppearsInUserMessage() {
        let concepts = ["て-form", "particle は", "polite present"]
        let (_, user, _) = PromptAssembler.assemble(query: "test", knownConcepts: concepts)
        XCTAssertTrue(user.contains("(3)"))
    }

    func testConceptsTruncatedAtLimit() {
        let limit = PromptAssembler.conceptLimit
        let included = (0..<limit).map { "known-concept-\($0)" }
        let excluded = (limit..<limit + 5).map { "dropped-concept-\($0)" }
        let (_, user, _) = PromptAssembler.assemble(query: "test", knownConcepts: included + excluded)
        XCTAssertTrue(user.contains("known-concept-0"))
        XCTAssertFalse(user.contains("dropped-concept-\(limit)"))
    }

    func testResponseSchemaEncodesAllRequiredFields() throws {
        let data = try JSONEncoder().encode(PromptAssembler.responseSchema)
        let json = String(data: data, encoding: .utf8)!
        XCTAssertTrue(json.contains("translations"))
        XCTAssertTrue(json.contains("breakdown"))
        XCTAssertTrue(json.contains("explanation"))
        XCTAssertTrue(json.contains("newConcepts"))
    }

    func testTranslationResponseDecodesFromValidJSON() throws {
        let json = """
        {
            "translations": ["遅れます", "遅刻します"],
            "breakdown": [
                {"token": "遅れ", "reading": "おくれ", "romaji": "okure", "gloss": "be late"},
                {"token": "ます", "reading": "ます", "romaji": "masu", "gloss": "polite ending"}
            ],
            "explanation": "Uses polite present tense.",
            "newConcepts": ["polite present tense"]
        }
        """.data(using: .utf8)!
        let response = try JSONDecoder().decode(TranslationResponse.self, from: json)
        XCTAssertEqual(response.translations, ["遅れます", "遅刻します"])
        XCTAssertEqual(response.breakdown.count, 2)
        XCTAssertEqual(response.breakdown[0].token, "遅れ")
        XCTAssertEqual(response.breakdown[1].romaji, "masu")
        XCTAssertEqual(response.explanation, "Uses polite present tense.")
        XCTAssertEqual(response.newConcepts, ["polite present tense"])
    }
}
