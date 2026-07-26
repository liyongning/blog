import Foundation

struct Product: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let priceInCents: Int

    static let samples = [
        Product(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
            name: "Runtime Notes",
            priceInCents: 1_990
        ),
        Product(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000002")!,
            name: "Rendering Map",
            priceInCents: 2_990
        ),
        Product(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000003")!,
            name: "Bridge Checklist",
            priceInCents: 990
        )
    ]
}

