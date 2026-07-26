import Combine
import Foundation
import JavaScriptCore
import UIKit

@MainActor
final class JavaScriptRuntime: ObservableObject {
    @Published private(set) var output = "尚未运行"
    @Published private(set) var lastError: String?

    private let virtualMachine: JSVirtualMachine
    private let context: JSContext
    private var nativeCallBlock: (@convention(block) (String) -> String)?

    init() {
        virtualMachine = JSVirtualMachine()
        context = JSContext(virtualMachine: virtualMachine)!

        context.name = "NativeWebLabs.JavaScriptBridge"
        context.exceptionHandler = { [weak self] _, exception in
            self?.lastError = exception?.toString() ?? "Unknown JavaScript exception"
        }

        nativeCallBlock = { [weak self] json in
            guard let self else {
                return Self.encodeFallbackError(
                    code: "RUNTIME_RELEASED",
                    message: "The native runtime is no longer available."
                )
            }
            return self.handle(json)
        }
        context.setObject(nativeCallBlock, forKeyedSubscript: "nativeCall" as NSString)
    }

    func runDemo() {
        lastError = nil
        let requestID = UUID().uuidString
        let script = """
        (() => {
          const request = {
            id: "\(requestID)",
            method: "deviceInfo",
            payload: { source: "JavaScriptCore" }
          };
          const response = JSON.parse(nativeCall(JSON.stringify(request)));
          if (response.error) {
            throw new Error(`${response.error.code}: ${response.error.message}`);
          }
          return `${response.result.platform} ${response.result.systemVersion}` +
            ` / called from ${response.result.source}`;
        })();
        """

        guard let value = context.evaluateScript(script), !value.isUndefined else {
            output = "JavaScript 没有返回结果"
            return
        }
        output = value.toString()
    }

    func raiseJavaScriptException() {
        lastError = nil
        _ = context.evaluateScript("throw new Error('A deliberate JavaScript failure')")
    }

    private func handle(_ json: String) -> String {
        do {
            let request = try BridgeCodec.decodeRequest(json)

            switch request.method {
            case "deviceInfo":
                return try BridgeCodec.encodeResponse(
                    BridgeResponse(
                        id: request.id,
                        result: [
                            "platform": UIDevice.current.systemName,
                            "systemVersion": UIDevice.current.systemVersion,
                            "source": request.payload["source", default: "unknown"]
                        ],
                        error: nil
                    )
                )
            default:
                return try BridgeCodec.encodeResponse(
                    BridgeResponse(
                        id: request.id,
                        result: nil,
                        error: BridgeError(
                            code: "METHOD_NOT_FOUND",
                            message: "Unsupported native method: \(request.method)"
                        )
                    )
                )
            }
        } catch {
            return Self.encodeFallbackError(
                code: "INVALID_REQUEST",
                message: error.localizedDescription
            )
        }
    }

    private static func encodeFallbackError(code: String, message: String) -> String {
        let response = BridgeResponse(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
            result: nil,
            error: BridgeError(code: code, message: message)
        )
        return (try? BridgeCodec.encodeResponse(response)) ?? """
        {"id":"00000000-0000-0000-0000-000000000000","result":null,\
        "error":{"code":"ENCODING_FAILED","message":"Could not encode an error response."}}
        """
    }
}

