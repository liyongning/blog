import SwiftUI
import WebKit

struct WebProductView: UIViewRepresentable {
    let products: [Product]

    func makeCoordinator() -> Coordinator {
        Coordinator(products: products)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView

        guard let url = Bundle.main.url(
            forResource: "product",
            withExtension: "html"
        ) else {
            context.coordinator.errorMessage = "product.html is missing from the app bundle."
            return webView
        }

        webView.loadFileURL(
            url,
            allowingReadAccessTo: url.deletingLastPathComponent()
        )
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.products = products
        if context.coordinator.didFinishNavigation {
            context.coordinator.renderProducts()
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        var products: [Product]
        var didFinishNavigation = false
        var errorMessage: String?

        init(products: [Product]) {
            self.products = products
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            didFinishNavigation = true
            renderProducts()
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            errorMessage = error.localizedDescription
        }

        func renderProducts() {
            guard let webView else { return }

            let payload: [[String: Any]] = products.map {
                [
                    "id": $0.id.uuidString,
                    "name": $0.name,
                    "priceInCents": $0.priceInCents
                ]
            }

            Task { @MainActor [weak self, weak webView] in
                guard let self, let webView else { return }

                do {
                    _ = try await webView.callAsyncJavaScript(
                        "window.renderProducts(products)",
                        arguments: ["products": payload],
                        in: nil,
                        contentWorld: .page
                    )
                } catch {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
