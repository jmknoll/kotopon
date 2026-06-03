// Represents a Gemini responseSchema definition.
// Using a class (not struct) to allow recursive `items` reference for array schemas.
final class GeminiSchema: Encodable, @unchecked Sendable {
    let type: String
    let description: String?
    let properties: [String: GeminiSchema]?
    let required: [String]?
    let items: GeminiSchema?

    private init(
        type: String,
        description: String? = nil,
        properties: [String: GeminiSchema]? = nil,
        required: [String]? = nil,
        items: GeminiSchema? = nil
    ) {
        self.type = type
        self.description = description
        self.properties = properties
        self.required = required
        self.items = items
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(type, forKey: .type)
        try c.encodeIfPresent(description, forKey: .description)
        try c.encodeIfPresent(properties, forKey: .properties)
        try c.encodeIfPresent(required, forKey: .required)
        try c.encodeIfPresent(items, forKey: .items)
    }

    private enum CodingKeys: String, CodingKey {
        case type, description, properties, required, items
    }

    // MARK: - Factory methods

    static func object(
        properties: [String: GeminiSchema],
        required: [String]? = nil
    ) -> GeminiSchema {
        GeminiSchema(type: "OBJECT", properties: properties, required: required)
    }

    static func array(of item: GeminiSchema, description: String? = nil) -> GeminiSchema {
        GeminiSchema(type: "ARRAY", description: description, items: item)
    }

    static func string(description: String? = nil) -> GeminiSchema {
        GeminiSchema(type: "STRING", description: description)
    }

    static var integer: GeminiSchema { GeminiSchema(type: "INTEGER") }
    static var number:  GeminiSchema { GeminiSchema(type: "NUMBER") }
    static var boolean: GeminiSchema { GeminiSchema(type: "BOOLEAN") }
}
