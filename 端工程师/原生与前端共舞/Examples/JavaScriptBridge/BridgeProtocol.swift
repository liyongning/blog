import Foundation

struct BridgeRequest: Codable, Equatable {
    let id: UUID
    let method: String
    let payload: [String: String]
}

struct BridgeError: Codable, Equatable, Error {
    let code: String
    let message: String
}

struct BridgeResponse: Codable, Equatable {
    let id: UUID
    let result: [String: String]?
    let error: BridgeError?

    private enum CodingKeys: String, CodingKey {
        case id
        case result
        case error
    }

    init(id: UUID, result: [String: String]?, error: BridgeError?) {
        self.id = id
        self.result = result
        self.error = error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        result = try container.decodeIfPresent([String: String].self, forKey: .result)
        error = try container.decodeIfPresent(BridgeError.self, forKey: .error)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)

        if let result {
            try container.encode(result, forKey: .result)
        } else {
            try container.encodeNil(forKey: .result)
        }

        if let error {
            try container.encode(error, forKey: .error)
        } else {
            try container.encodeNil(forKey: .error)
        }
    }
}

enum BridgeCodec {
    private static let decoder = JSONDecoder()
    private static let encoder = JSONEncoder()

    static func decodeRequest(_ json: String) throws -> BridgeRequest {
        try decoder.decode(BridgeRequest.self, from: Data(json.utf8))
    }

    static func encodeResponse(_ response: BridgeResponse) throws -> String {
        let data = try encoder.encode(response)
        guard let json = String(data: data, encoding: .utf8) else {
            throw BridgeError(
                code: "ENCODING_FAILED",
                message: "The response is not valid UTF-8."
            )
        }
        return json
    }
}
