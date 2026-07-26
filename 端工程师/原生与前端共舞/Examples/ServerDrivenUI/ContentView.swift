import SwiftUI

struct ContentView: View {
    private enum PageState {
        case localFallback
        case remote(PageSchema)
    }

    @State private var pageState: PageState = .localFallback
    @State private var status = "尚未加载远端页面描述。"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                controls
                    .padding()

                Divider()

                renderedPage
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(.thinMaterial)
            }
            .navigationTitle("受控动态页面")
        }
    }

    private var controls: some View {
        ViewThatFits {
            HStack {
                loadButtons
            }
            VStack(alignment: .leading) {
                loadButtons
            }
        }
    }

    @ViewBuilder
    private var loadButtons: some View {
        Button("合法 Schema") {
            loadBundledPage()
        }
        .buttonStyle(.borderedProminent)

        Button("未知组件") {
            load(json: Self.unknownComponentJSON)
        }
        .buttonStyle(.bordered)

        Button("新协议版本") {
            load(json: Self.futureProtocolJSON)
        }
        .buttonStyle(.bordered)
    }

    @ViewBuilder
    private var renderedPage: some View {
        switch pageState {
        case .localFallback:
            ContentUnavailableView(
                "展示本地安全页",
                systemImage: "shield.checkered",
                description: Text("远端描述不可用或不受支持，客户端没有猜测执行。")
            )
        case let .remote(page):
            SDUIRenderer(page: page, onAction: handle)
        }
    }

    private func loadBundledPage() {
        do {
            guard let url = Bundle.main.url(
                forResource: "sample-page",
                withExtension: "json"
            ) else {
                throw CocoaError(.fileNoSuchFile)
            }
            try load(data: Data(contentsOf: url))
        } catch {
            failClosed(with: error)
        }
    }

    private func load(json: String) {
        do {
            try load(data: Data(json.utf8))
        } catch {
            failClosed(with: error)
        }
    }

    private func load(data: Data) throws {
        let page = try JSONDecoder().decode(PageSchema.self, from: data)
        try SchemaValidator.validate(page)
        pageState = .remote(page)
        status = "协议与能力检查通过，正在渲染本地白名单组件。"
    }

    private func failClosed(with error: Error) {
        pageState = .localFallback
        status = "已拒绝远端描述：\(error.localizedDescription)"
    }

    private func handle(_ action: Action) {
        switch action {
        case let .openAllowlistedRoute(route):
            status = "模拟打开本地白名单路由：\(route)"
        case let .track(event):
            status = "模拟记录白名单埋点：\(event)"
        }
    }

    private static let unknownComponentJSON = """
    {
      "protocolVersion": 1,
      "minimumAppVersion": 1,
      "root": {
        "type": "downloadAndExecute",
        "value": "https://example.invalid/code"
      }
    }
    """

    private static let futureProtocolJSON = """
    {
      "protocolVersion": 2,
      "minimumAppVersion": 1,
      "root": {
        "type": "text",
        "value": "未来协议",
        "style": "headline"
      }
    }
    """
}
