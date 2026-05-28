import SwiftData
import Foundation

@Model
final class Concept {
    @Attribute(.unique) var label: String
    var firstSeen: Date
    var lastSeen: Date
    var encounterCount: Int

    init(label: String, firstSeen: Date = .now) {
        self.label = label
        self.firstSeen = firstSeen
        self.lastSeen = firstSeen
        self.encounterCount = 1
    }
}
