import XCTest
@testable import AdaptivePhrasebook

// MARK: - URLProtocol stub

final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = MockURLProtocol.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Tests

final class GeminiClientTests: XCTestCase {
    var client: GeminiClient!

    override func setUp() {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        client = GeminiClient(session: URLSession(configuration: config))
    }

    override func tearDown() {
        MockURLProtocol.handler = nil
        client = nil
    }

    // MARK: - Helpers

    private struct SimpleResult: Decodable, Equatable {
        let value: String
    }

    private func geminiResponse(jsonText: String, status: Int = 200) -> (HTTPURLResponse, Data) {
        let body = """
        {
          "candidates": [{
            "content": {
              "parts": [{"text": \(jsonText)}],
              "role": "model"
            },
            "finishReason": "STOP"
          }]
        }
        """
        return (
            HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: status, httpVersion: nil, headerFields: nil)!,
            body.data(using: .utf8)!
        )
    }

    // MARK: - Success

    func testSuccessfulResponseIsDecoded() async throws {
        MockURLProtocol.handler = { _ in
            self.geminiResponse(jsonText: #""{\"value\": \"hello\"}""#)
        }
        let result: SimpleResult = try await client.generate(
            apiKey: "test-key",
            system: "system",
            user: "user",
            schema: .object(properties: ["value": .string()])
        )
        XCTAssertEqual(result, SimpleResult(value: "hello"))
    }

    // MARK: - HTTP errors

    func testHTTPErrorThrowsGeminiError() async throws {
        MockURLProtocol.handler = { _ in
            let body = #"{"error": {"code": 400, "message": "API key not valid."}}"#
            return (
                HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: 400, httpVersion: nil, headerFields: nil)!,
                body.data(using: .utf8)!
            )
        }
        do {
            let _: SimpleResult = try await client.generate(
                apiKey: "bad-key", system: "s", user: "u",
                schema: .object(properties: ["value": .string()])
            )
            XCTFail("Expected GeminiError.httpError")
        } catch GeminiError.httpError(let code, let message) {
            XCTAssertEqual(code, 400)
            XCTAssertTrue(message.contains("API key"))
        }
    }

    // MARK: - Network errors

    func testNetworkErrorIsWrapped() async throws {
        MockURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        do {
            let _: SimpleResult = try await client.generate(
                apiKey: "key", system: "s", user: "u",
                schema: .object(properties: ["value": .string()])
            )
            XCTFail("Expected GeminiError.networkError")
        } catch GeminiError.networkError {
            // pass
        }
    }

    // MARK: - Empty / malformed response

    func testEmptyResponseThrows() async throws {
        MockURLProtocol.handler = { _ in
            let body = #"{"candidates": []}"#
            return (
                HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                body.data(using: .utf8)!
            )
        }
        do {
            let _: SimpleResult = try await client.generate(
                apiKey: "key", system: "s", user: "u",
                schema: .object(properties: ["value": .string()])
            )
            XCTFail("Expected GeminiError.emptyResponse")
        } catch GeminiError.emptyResponse {
            // pass
        }
    }

    func testMalformedJSONInResponseThrowsDecodingError() async throws {
        MockURLProtocol.handler = { _ in
            // Valid Gemini wrapper but the inner text is not valid JSON
            self.geminiResponse(jsonText: #""not valid json at all""#)
        }
        do {
            let _: SimpleResult = try await client.generate(
                apiKey: "key", system: "s", user: "u",
                schema: .object(properties: ["value": .string()])
            )
            XCTFail("Expected GeminiError.decodingError")
        } catch GeminiError.decodingError {
            // pass
        }
    }
}
