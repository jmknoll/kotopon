import SwiftData
import Foundation

@Model
final class PhraseEntry {
    var query: String
    var timestamp: Date
    var translations: [String]
    var breakdown: [BreakdownItem]
    var explanation: String
    var rawResponse: String?

    init(
        query: String,
        timestamp: Date = .now,
        translations: [String] = [],
        breakdown: [BreakdownItem] = [],
        explanation: String = "",
        rawResponse: String? = nil
    ) {
        self.query = query
        self.timestamp = timestamp
        self.translations = translations
        self.breakdown = breakdown
        self.explanation = explanation
        self.rawResponse = rawResponse
    }
}
