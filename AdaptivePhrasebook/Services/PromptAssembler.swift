import Foundation

struct PromptAssembler {
    // Resolved at Step 8: inject at most the 50 most recently added concepts.
    // The caller should pass labels sorted ascending by firstSeen so the tail is freshest.
    static let maxConceptsInjected = 50

    struct Output {
        let system: String
        let user: String
    }

    // MARK: - Response schema

    // Matches TranslationResponse below. Pass to GeminiClient.generate(schema:).
    static let responseSchema: GeminiSchema = .object(
        properties: [
            "translations": .array(
                of: .string(description: "A natural Japanese translation of the input phrase"),
                description: "One or more Japanese translations"
            ),
            "breakdown": .array(
                of: .object(
                    properties: [
                        "token":   .string(description: "Japanese token as it appears in the translation"),
                        "reading": .string(description: "Hiragana or katakana reading of the token"),
                        "romaji":  .string(description: "Romanized (romaji) reading of the token"),
                        "gloss":   .string(description: "English meaning of the token")
                    ],
                    required: ["token", "reading", "romaji", "gloss"]
                ),
                description: "Word-by-word breakdown of the primary translation"
            ),
            "explanation": .string(
                description: "Natural-language explanation of grammar and usage, calibrated to the learner's concept set"
            ),
            "newConcepts": .array(
                of: .object(
                    properties: [
                        "label":          .string(description: "The concept name, e.g. 'masu form' or 'te-form'"),
                        "explanation":    .string(description: "One or two sentences explaining what this concept is and how it works"),
                        "exampleSentence": .string(description: "A short Japanese sentence illustrating the concept")
                    ],
                    required: ["label", "explanation", "exampleSentence"]
                ),
                description: "Concepts introduced in this response that were absent from the learner's existing set"
            )
        ],
        required: ["translations", "breakdown", "explanation", "newConcepts"]
    )

    // MARK: - Assembly

    func assemble(query: String, concepts: [String]) -> Output {
        let injected = Array(concepts.suffix(Self.maxConceptsInjected))
        return Output(system: buildSystem(concepts: injected), user: buildUser(query: query))
    }
}

// MARK: - Prompt builders

private extension PromptAssembler {
    func buildSystem(concepts: [String]) -> String {
        var lines: [String] = [
            "You are a Japanese language tutor helping an English speaker learn natural Japanese through practical phrases.",
            "",
            "For every query return a JSON object with exactly these fields:",
            "- translations: one or more natural Japanese translations of the input phrase",
            "- breakdown: word-by-word token array for the primary translation; each token has token (Japanese), reading (hiragana/katakana), romaji, and gloss (English meaning)",
            "- explanation: concise natural-language explanation of the grammar and usage",
            "- newConcepts: for each grammar or vocabulary concept introduced that is NOT in the learner's existing set, provide a label, a one-to-two sentence explanation of what the concept is and how it works, and a short Japanese example sentence illustrating it",
            ""
        ]

        if concepts.isEmpty {
            lines.append("The learner is a complete beginner with no prior concept set. Explain everything from scratch without assuming any Japanese knowledge.")
        } else {
            lines.append("The learner has encountered the following concepts. Reference them by label when relevant rather than re-explaining them, and calibrate explanation depth to match this level:")
            lines.append("")
            lines.append(contentsOf: concepts.map { "- \($0)" })
            lines.append("")
            lines.append("Only include a concept in newConcepts if its label is genuinely absent from the list above.")
        }

        return lines.joined(separator: "\n")
    }

    func buildUser(query: String) -> String {
        "Translate this English phrase into Japanese: \(query)"
    }
}

// MARK: - Decodable response type

// Raw response decoded from GeminiClient. Step 11 maps this into app model types via ResponseParser.
struct TranslationResponse: Codable {
    let translations: [String]
    let breakdown: [BreakdownToken]
    let explanation: String
    let newConcepts: [ConceptEntry]

    struct BreakdownToken: Codable {
        let token: String
        let reading: String
        let romaji: String
        let gloss: String
    }

    struct ConceptEntry: Codable {
        let label: String
        let explanation: String
        let exampleSentence: String
    }
}
