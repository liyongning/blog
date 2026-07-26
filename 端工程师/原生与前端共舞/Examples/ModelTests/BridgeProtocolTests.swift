import Foundation

@main
enum BridgeProtocolTests {
    static func main() throws {
        try decodesARequestFromJavaScript()
        try encodesASuccessResponseForJavaScript()
        rejectsMalformedJSON()
        print("BridgeProtocolTests passed.")
    }

    private static func decodesARequestFromJavaScript() throws {
        let json = """
        {
          "id": "00000000-0000-0000-0000-000000000001",
          "method": "deviceInfo",
          "payload": { "source": "web" }
        }
        """

        let request = try BridgeCodec.decodeRequest(json)

        precondition(
            request.id == UUID(uuidString: "00000000-0000-0000-0000-000000000001"),
            "The request ID must survive decoding."
        )
        precondition(request.method == "deviceInfo", "The method must survive decoding.")
        precondition(request.payload == ["source": "web"], "The payload must survive decoding.")
    }

    private static func encodesASuccessResponseForJavaScript() throws {
        let response = BridgeResponse(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            result: ["platform": "iOS"],
            error: nil
        )

        let json = try BridgeCodec.encodeResponse(response)
        let data = try JSONSerialization.jsonObject(with: Data(json.utf8))
        let object = try cast(data, to: [String: Any].self)
        let result = try cast(object["result"], to: [String: String].self)

        precondition(
            object["id"] as? String == "00000000-0000-0000-0000-000000000002",
            "The response must contain the matching request ID."
        )
        precondition(result == ["platform": "iOS"], "The response result must be encoded.")
        precondition(object["error"] is NSNull, "A success response must encode a null error.")
    }

    private static func rejectsMalformedJSON() {
        do {
            _ = try BridgeCodec.decodeRequest("{not-json}")
            preconditionFailure("Malformed JSON must be rejected.")
        } catch {
            // Expected: the transport must fail before dispatching an invalid request.
        }
    }

    private static func cast<T>(_ value: Any?, to type: T.Type) throws -> T {
        guard let value = value as? T else {
            throw TestFailure.unexpectedType(String(describing: value))
        }
        return value
    }
}

private enum TestFailure: Error {
    case unexpectedType(String)
}
