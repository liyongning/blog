import Foundation

struct PageSchema: Codable, Equatable {
    let protocolVersion: Int
    let minimumAppVersion: Int
    let root: ComponentNode
}

enum TextStyle: String, Codable, Equatable {
    case body
    case headline
}

enum LayoutAxis: String, Codable, Equatable {
    case horizontal
    case vertical
}

enum Action: Codable, Equatable {
    case openAllowlistedRoute(String)
    case track(String)

    private enum CodingKeys: String, CodingKey {
        case type
        case value
    }

    private enum Kind: String, Codable {
        case openRoute
        case track
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .type)
        let value = try container.decode(String.self, forKey: .value)

        switch kind {
        case .openRoute:
            self = .openAllowlistedRoute(value)
        case .track:
            self = .track(value)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case let .openAllowlistedRoute(route):
            try container.encode(Kind.openRoute, forKey: .type)
            try container.encode(route, forKey: .value)
        case let .track(event):
            try container.encode(Kind.track, forKey: .type)
            try container.encode(event, forKey: .value)
        }
    }
}

indirect enum ComponentNode: Codable, Equatable {
    case text(value: String, style: TextStyle)
    case image(assetName: String)
    case button(title: String, action: Action)
    case stack(axis: LayoutAxis, spacing: Double, children: [ComponentNode])

    private enum CodingKeys: String, CodingKey {
        case type
        case value
        case style
        case assetName
        case title
        case action
        case axis
        case spacing
        case children
    }

    private enum Kind: String, Codable {
        case text
        case image
        case button
        case stack
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        guard let kind = Kind(rawValue: type) else {
            throw SchemaError.unsupportedComponent(type)
        }

        switch kind {
        case .text:
            self = .text(
                value: try container.decode(String.self, forKey: .value),
                style: try container.decode(TextStyle.self, forKey: .style)
            )
        case .image:
            self = .image(
                assetName: try container.decode(String.self, forKey: .assetName)
            )
        case .button:
            self = .button(
                title: try container.decode(String.self, forKey: .title),
                action: try container.decode(Action.self, forKey: .action)
            )
        case .stack:
            self = .stack(
                axis: try container.decode(LayoutAxis.self, forKey: .axis),
                spacing: try container.decode(Double.self, forKey: .spacing),
                children: try container.decode([ComponentNode].self, forKey: .children)
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case let .text(value, style):
            try container.encode(Kind.text, forKey: .type)
            try container.encode(value, forKey: .value)
            try container.encode(style, forKey: .style)
        case let .image(assetName):
            try container.encode(Kind.image, forKey: .type)
            try container.encode(assetName, forKey: .assetName)
        case let .button(title, action):
            try container.encode(Kind.button, forKey: .type)
            try container.encode(title, forKey: .title)
            try container.encode(action, forKey: .action)
        case let .stack(axis, spacing, children):
            try container.encode(Kind.stack, forKey: .type)
            try container.encode(axis, forKey: .axis)
            try container.encode(spacing, forKey: .spacing)
            try container.encode(children, forKey: .children)
        }
    }
}

enum SchemaError: Error, Equatable, LocalizedError {
    case unsupportedProtocolVersion(received: Int, supported: Int)
    case clientTooOld(required: Int, current: Int)
    case unsupportedComponent(String)
    case disallowedAsset(String)
    case disallowedRoute(String)
    case invalidValue(String)

    var errorDescription: String? {
        switch self {
        case let .unsupportedProtocolVersion(received, supported):
            "协议版本 \(received) 不受支持，客户端只支持 \(supported)。"
        case let .clientTooOld(required, current):
            "页面至少需要客户端版本 \(required)，当前为 \(current)。"
        case let .unsupportedComponent(type):
            "组件类型 \(type) 不在本地能力白名单中。"
        case let .disallowedAsset(name):
            "资源 \(name) 不在本地资源白名单中。"
        case let .disallowedRoute(route):
            "路由 \(route) 不在跳转白名单中。"
        case let .invalidValue(reason):
            "Schema 字段不合法：\(reason)"
        }
    }
}

enum SchemaValidator {
    static let supportedProtocolVersion = 1
    static let currentAppVersion = 1

    private static let allowedAssets = Set([
        "course-cover",
        "bridge-icon"
    ])

    private static let allowedRoutes = Set([
        "course/detail",
        "course/bridge",
        "help"
    ])

    static func validate(_ schema: PageSchema) throws {
        guard schema.protocolVersion == supportedProtocolVersion else {
            throw SchemaError.unsupportedProtocolVersion(
                received: schema.protocolVersion,
                supported: supportedProtocolVersion
            )
        }

        guard schema.minimumAppVersion <= currentAppVersion else {
            throw SchemaError.clientTooOld(
                required: schema.minimumAppVersion,
                current: currentAppVersion
            )
        }

        try validate(schema.root, depth: 0)
    }

    private static func validate(_ node: ComponentNode, depth: Int) throws {
        guard depth <= 20 else {
            throw SchemaError.invalidValue("组件嵌套深度超过 20。")
        }

        switch node {
        case let .text(value, _):
            guard !value.isEmpty, value.count <= 2_000 else {
                throw SchemaError.invalidValue("文本必须为 1...2000 个字符。")
            }
        case let .image(assetName):
            guard allowedAssets.contains(assetName) else {
                throw SchemaError.disallowedAsset(assetName)
            }
        case let .button(title, action):
            guard !title.isEmpty, title.count <= 100 else {
                throw SchemaError.invalidValue("按钮标题必须为 1...100 个字符。")
            }
            try validate(action)
        case let .stack(_, spacing, children):
            guard (0...64).contains(spacing) else {
                throw SchemaError.invalidValue("spacing 必须位于 0...64。")
            }
            guard children.count <= 100 else {
                throw SchemaError.invalidValue("单个 Stack 最多包含 100 个子组件。")
            }
            for child in children {
                try validate(child, depth: depth + 1)
            }
        }
    }

    private static func validate(_ action: Action) throws {
        switch action {
        case let .openAllowlistedRoute(route):
            guard allowedRoutes.contains(route) else {
                throw SchemaError.disallowedRoute(route)
            }
        case let .track(event):
            guard !event.isEmpty, event.count <= 100 else {
                throw SchemaError.invalidValue("埋点名必须为 1...100 个字符。")
            }
        }
    }
}
