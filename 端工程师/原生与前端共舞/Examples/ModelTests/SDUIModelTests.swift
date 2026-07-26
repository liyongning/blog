import Foundation

@main
enum SDUIModelTests {
    static func main() throws {
        try acceptsAKnownSchema()
        rejectsAnUnsupportedProtocolVersion()
        rejectsADisallowedRoute()
        rejectsAnUnknownComponentType()
        print("SDUIModelTests passed.")
    }

    private static func acceptsAKnownSchema() throws {
        let schema = PageSchema(
            protocolVersion: 1,
            minimumAppVersion: 1,
            root: .stack(
                axis: .vertical,
                spacing: 12,
                children: [
                    .text(value: "Bridge Course", style: .headline),
                    .image(assetName: "course-cover"),
                    .button(
                        title: "查看详情",
                        action: .openAllowlistedRoute("course/detail")
                    )
                ]
            )
        )

        try SchemaValidator.validate(schema)
    }

    private static func rejectsAnUnsupportedProtocolVersion() {
        let schema = PageSchema(
            protocolVersion: 2,
            minimumAppVersion: 1,
            root: .text(value: "New protocol", style: .body)
        )

        expect(
            .unsupportedProtocolVersion(received: 2, supported: 1)
        ) {
            try SchemaValidator.validate(schema)
        }
    }

    private static func rejectsADisallowedRoute() {
        let schema = PageSchema(
            protocolVersion: 1,
            minimumAppVersion: 1,
            root: .button(
                title: "危险跳转",
                action: .openAllowlistedRoute("system/arbitrary-command")
            )
        )

        expect(.disallowedRoute("system/arbitrary-command")) {
            try SchemaValidator.validate(schema)
        }
    }

    private static func rejectsAnUnknownComponentType() {
        let json = """
        {
          "protocolVersion": 1,
          "minimumAppVersion": 1,
          "root": {
            "type": "downloadAndExecute",
            "value": "https://example.invalid/code"
          }
        }
        """

        do {
            _ = try JSONDecoder().decode(PageSchema.self, from: Data(json.utf8))
            preconditionFailure("Unknown components must fail closed.")
        } catch let error as SchemaError {
            precondition(
                error == .unsupportedComponent("downloadAndExecute"),
                "The decoder must preserve the rejected component type."
            )
        } catch {
            preconditionFailure("Unexpected error: \(error)")
        }
    }

    private static func expect(
        _ expected: SchemaError,
        operation: () throws -> Void
    ) {
        do {
            try operation()
            preconditionFailure("Expected SchemaError: \(expected)")
        } catch let error as SchemaError {
            precondition(error == expected, "Expected \(expected), received \(error)")
        } catch {
            preconditionFailure("Unexpected error: \(error)")
        }
    }
}
