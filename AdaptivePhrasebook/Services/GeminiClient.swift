import Foundation

enum GeminiError: Error, LocalizedError {
    case missingAPIKey
    case networkError(Error)
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "No API key set. Add your Gemini API key in Settings."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .httpError(let code, let message):
            return "API error \(code): \(message)"
        case .emptyResponse:
            return "The model returned an empty response."
        case .decodingError(let error):
            return "Could not parse the response: \(error.localizedDescription)"
        }
    }
}

struct GeminiClient: Sendable {
    static let model = "gemini-3.1-flash-lite"

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func generate<T: Decodable>(
        apiKey: String,
        system: String,
        user: String,
        schema: GeminiSchema,
        as _: T.Type = T.self
    ) async throws -> T {
        var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(Self.model):generateContent"
        )!
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            GeminiRequest(system: system, user: user, schema: schema)
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw GeminiError.networkError(error)
        }

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let message = (try? JSONDecoder().decode(GeminiAPIErrorResponse.self, from: data))?.error.message
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw GeminiError.httpError(statusCode: http.statusCode, message: message)
        }

        let geminiResponse: GeminiResponse
        do {
            geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        } catch {
            throw GeminiError.decodingError(error)
        }

        guard let text = geminiResponse.candidates.first?.content.parts.first?.text,
              let jsonData = text.data(using: .utf8)
        else { throw GeminiError.emptyResponse }

        do {
            return try JSONDecoder().decode(T.self, from: jsonData)
        } catch {
            throw GeminiError.decodingError(error)
        }
    }
}

// MARK: - Private request / response types

private struct GeminiRequest: Encodable {
    let contents: [Content]
    let systemInstruction: Content
    let generationConfig: GenerationConfig

    init(system: String, user: String, schema: GeminiSchema) {
        self.contents = [Content(role: "user", parts: [Part(text: user)])]
        self.systemInstruction = Content(role: "system", parts: [Part(text: system)])
        self.generationConfig = GenerationConfig(schema: schema)
    }

    struct Content: Encodable {
        let role: String
        let parts: [Part]
    }

    struct Part: Encodable {
        let text: String
    }

    struct GenerationConfig: Encodable {
        let responseMimeType: String
        let responseSchema: GeminiSchema

        init(schema: GeminiSchema) {
            self.responseMimeType = "application/json"
            self.responseSchema = schema
        }
    }
}

private struct GeminiResponse: Decodable {
    let candidates: [Candidate]

    struct Candidate: Decodable {
        let content: Content

        struct Content: Decodable {
            let parts: [Part]

            struct Part: Decodable {
                let text: String
            }
        }
    }
}

private struct GeminiAPIErrorResponse: Decodable {
    let error: APIError

    struct APIError: Decodable {
        let code: Int
        let message: String
    }
}
