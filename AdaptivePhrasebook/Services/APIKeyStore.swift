import Observation

@MainActor
@Observable
final class APIKeyStore {
    private(set) var hasKey: Bool = false

    init() {
        hasKey = (try? KeychainWrapper.geminiAPIKey.load()) != nil
    }

    func save(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        try KeychainWrapper.geminiAPIKey.save(trimmed)
        hasKey = true
    }

    func clear() throws {
        try KeychainWrapper.geminiAPIKey.delete()
        hasKey = false
    }

    // Returns the raw key for use by GeminiClient. Nil means no key is stored.
    func currentKey() throws -> String? {
        try KeychainWrapper.geminiAPIKey.load()
    }
}
