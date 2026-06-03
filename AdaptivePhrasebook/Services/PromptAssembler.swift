import Foundation

// Decodable type that matches the structured Gemini response schema.
// Used by GeminiClient.generate and later by ResponseParser (Step 11).
struct TranslationResponse: Decodable {
    let translations: [String]
    let breakdown: [BreakdownItem]
    let explanation: String
    let newConcepts: [String]
}

enum PromptAssembler {
    // Resolves the Step 8 open question: cap at 50 labels, most-recently-seen first.
    // Beyond this the prompt grows without meaningfully improving explanation quality.
    static let conceptLimit = 50

    static func assemble(
        query: String,
        knownConcepts: [String]
    ) -> (system: String, user: String, schema: GeminiSchema) {
        (
            system: systemPrompt(),
            user: userMessage(query: query, knownConcepts: Array(knownConcepts.prefix(conceptLimit))),
            schema: responseSchema
        )
    }

    // MARK: - Response schema

    static let responseSchema: GeminiSchema = .object(
        properties: [
            "translations": .array(
                of: .string(description: "Japanese rendering of the phrase"),
                description: "One or more Japanese translations"
            ),
            "breakdown": .array(
                of: .object(
                    properties: [
                        "token":   .string(description: "Kanji or kana as it appears in the translation"),
                        "reading": .string(description: "Hiragana or katakana reading"),
                        "romaji":  .string(description: "Romanized pronunciation"),
                        "gloss":   .string(description: "English meaning of this token")
                    ],
                    required: ["token", "reading", "romaji", "gloss"]
                ),
                description: "Word-by-word decomposition of the primary translation"
            ),
            "explanation": .string(description: "Adaptive explanation calibrated to the user's known concepts"),
            "newConcepts": .array(
                of: .string(description: "Short reusable label for a grammar pattern or vocabulary concept"),
                description: "Concepts that are genuinely new to this user"
            )
        ],
        required: ["translations", "breakdown", "explanation", "newConcepts"]
    )

    // MARK: - Prompt text

    private static func systemPrompt() -> String {
        """
        You are a Japanese language tutor embedded in an adaptive phrasebook app.

        TASK
        Translate the English phrase in the user message into Japanese and explain it adaptively.

        RESPONSE FORMAT
        Return a JSON object with exactly these fields:
        - translations: one or more Japanese renderings of the phrase
        - breakdown: word-by-word decomposition of the primary translation; each item must have \
        token (kanji/kana as written), reading (hiragana/katakana reading), romaji (romanization), \
        gloss (English meaning)
        - explanation: natural-language explanation of the grammar and vocabulary used
        - newConcepts: short reusable labels (e.g., "て-form", "particle は", "polite present tense") \
        for grammar patterns or vocabulary that are genuinely new to this user — not already in their \
        known concepts list

        ADAPTING TO THE USER'S LEVEL
        The user message includes the concepts the user already knows.
        - Empty list → assume a complete beginner; explain from first principles.
        - Few concepts (1–10) → introduce structure carefully; reference known concepts by label.
        - Many concepts → be concise and technical; skip re-explaining patterns the user already knows.

        When a known concept appears in the translation, reference it by its exact label in the explanation.
        Do not add a concept to newConcepts if it is already in the user's known concepts list.
        """
    }

    private static func userMessage(query: String, knownConcepts: [String]) -> String {
        let conceptList = knownConcepts.isEmpty
            ? "none — treat me as a complete beginner"
            : knownConcepts.joined(separator: ", ")
        return """
        Phrase to translate: \(query)

        My known Japanese concepts (\(knownConcepts.count)): \(conceptList)
        """
    }
}
