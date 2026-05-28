import XCTest
@testable import AdaptivePhrasebook

final class KeychainWrapperTests: XCTestCase {
    // Uses a test-specific key so it never touches production Keychain data.
    let wrapper = KeychainWrapper(service: "com.jmknoll.adaptivedict.tests", key: "test-api-key")

    override func tearDown() async throws {
        try wrapper.delete()
    }

    func testSaveAndLoad() throws {
        try wrapper.save("sk-test-abc123")
        XCTAssertEqual(try wrapper.load(), "sk-test-abc123")
    }

    func testLoadReturnsNilWhenNotSet() throws {
        XCTAssertNil(try wrapper.load())
    }

    func testSaveOverwritesPreviousValue() throws {
        try wrapper.save("first-key")
        try wrapper.save("second-key")
        XCTAssertEqual(try wrapper.load(), "second-key")
    }

    func testDeleteRemovesValue() throws {
        try wrapper.save("some-key")
        try wrapper.delete()
        XCTAssertNil(try wrapper.load())
    }

    func testDeleteWhenNotSetDoesNotThrow() {
        XCTAssertNoThrow(try wrapper.delete())
    }
}
