import SwiftUI

struct ContentView: View {
    private let products = Product.samples

    var body: some View {
        TabView {
            NavigationStack {
                List(products) { product in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(product.name)
                            .font(.headline)
                        Text(
                            Double(product.priceInCents) / 100,
                            format: .currency(code: "CNY")
                        )
                        .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("SwiftUI")
                .safeAreaInset(edge: .bottom) {
                    boundaryNote(
                        "复用了 Product 数据；列表、排版、无障碍和渲染由 SwiftUI 实现。"
                    )
                }
            }
            .tabItem {
                Label("Native", systemImage: "swift")
            }

            NavigationStack {
                WebProductView(products: products)
                    .navigationTitle("WKWebView")
                    .safeAreaInset(edge: .bottom) {
                        boundaryNote(
                            "复用了 Product 数据；HTML、CSS、WebKit 和消息序列化仍是另一套 UI 边界。"
                        )
                    }
            }
            .tabItem {
                Label("Web", systemImage: "safari")
            }
        }
    }

    private func boundaryNote(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial)
    }
}

#Preview {
    ContentView()
}

