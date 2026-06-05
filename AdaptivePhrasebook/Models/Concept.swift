import SwiftData
import Foundation

@Model
final class Concept {
    @Attribute(.unique) var label: String
    var firstSeen: Date
    var lastSeen: Date
    var encounterCount: Int
    var explanation: String
    var exampleSentence: String

    init(label: String, firstSeen: Date = .now, explanation: String = "", exampleSentence: String = "") {
        self.label = label
        self.firstSeen = firstSeen
        self.lastSeen = firstSeen
        self.encounterCount = 1
        self.explanation = explanation
        self.exampleSentence = exampleSentence
    }
}
