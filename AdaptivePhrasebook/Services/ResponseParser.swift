import Foundation

struct ResponseParser {
    static func phraseEntry(from response: TranslationResponse, query: String) -> PhraseEntry {
        let breakdown = response.breakdown.map {
            BreakdownItem(token: $0.token, reading: $0.reading, romaji: $0.romaji, gloss: $0.gloss)
        }
        return PhraseEntry(
            query: query,
            translations: response.translations,
            breakdown: breakdown,
            explanation: response.explanation
        )
    }
}
