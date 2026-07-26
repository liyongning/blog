import SwiftUI

struct ContentView: View {
    @StateObject private var runtime = JavaScriptRuntime()

    var body: some View {
        NavigationStack {
            List {
                Section("JavaScript → Swift → JavaScript") {
                    Button("运行双向调用") {
                        runtime.runDemo()
                    }
                    Text(runtime.output)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                }

                Section("异常边界") {
                    Button("触发 JavaScript 异常", role: .destructive) {
                        runtime.raiseJavaScriptException()
                    }

                    if let error = runtime.lastError {
                        Text(error)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    } else {
                        Text("异常会由 JSContext.exceptionHandler 统一接收。")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("线程模型") {
                    Text(
                        "JavaScriptCore API 可以从不同线程调用，但同一 JSVirtualMachine " +
                        "中的执行会串行等待。本实验把 Context 收敛到 MainActor；需要真正并发时，" +
                        "应创建相互隔离的 VM，并通过可序列化消息传值。"
                    )
                }
            }
            .navigationTitle("JavaScript Bridge")
        }
    }
}

#Preview {
    ContentView()
}

