# 第一讲｜Swift 与 JavaScript 如何双向通信

> 本讲标记：  
> **稳定原理**：运行时隔离、跨边界协议、生命周期与错误模型。  
> **当前实现**：JavaScriptCore、WKWebView Script Message、Hermes。  
> **工程判断**：Bridge 是否值得使用，以及应该开放多少原生能力。

## 本讲要解决的问题

前端工程师第一次接触 Hybrid App，往往会把问题理解为：“怎样让 JavaScript 调一个 Swift 方法？”

这只是最表层的问题。真正进入生产环境后，你要回答的是：

- JavaScript 究竟运行在哪个虚拟机和执行环境里？
- Swift 和 JavaScript 的值如何转换，谁持有谁？
- 两端同时发请求时，怎样识别响应属于哪一次调用？
- JavaScript 抛异常、Native 超时或页面销毁时，调用如何结束？
- JavaScriptCore 和 WKWebView 都运行 JavaScript，为什么通信方法完全不同？
- React Native 使用 JavaScript，是不是也依赖 iOS 的 JavaScriptCore？

如果只实现一个全局函数，Demo 很快能跑起来；如果没有协议、线程、内存和安全模型，业务越多，Bridge 越像一个没有类型系统、没有权限控制的远程调用系统。

本讲的目标就是把这个系统补完整。

## 一、先用前端知识建立直觉

### 1. JavaScript 引擎不等于浏览器

浏览器给我们的整体感受是：

```text
JavaScript + DOM + fetch + timer + storage + rendering
```

但 JavaScript 语言本身并没有 DOM、网络、定时器和页面。以浏览器为例：

- JavaScript 引擎负责解析和执行 ECMAScript；
- WebKit/Blink 提供 DOM、事件、网络等 Web API；
- 浏览器事件循环负责安排任务；
- 渲染引擎负责布局、绘制与合成。

JavaScriptCore 是 WebKit 使用的 JavaScript 引擎，也是 Apple 对 App 开放的系统框架。把 JavaScriptCore 嵌入 App 后，你首先得到的是 ECMAScript 执行能力，而不是一个隐藏的浏览器。

这和 Node.js 使用 V8、再由 Node 提供文件系统和网络 API 是同一种分层思路：

```mermaid
flowchart LR
    JS["JavaScript 代码"] --> Engine["JavaScript 引擎"]
    Engine --> Host["宿主提供的 API"]
    Host --> OS["操作系统能力"]
```

宿主是浏览器时，Host API 里有 DOM；宿主是我们的 iOS App 时，Host API 由 Swift 决定。

### 2. `JSContext` 可以类比什么

ECMAScript 规范里有 Realm 的概念：每个 Realm 拥有自己的全局对象、内建对象以及关联状态。浏览器的不同 Window、iframe 或 Worker，通常会涉及不同的 Realm 或 Agent。

`JSContext` 可以帮助你建立类似直觉：

- 它有自己的全局对象；
- 在其中声明的变量和函数属于该 Context；
- Swift 可以向它的全局对象写入宿主能力；
- 执行脚本会在该 Context 中产生 `JSValue`。

但不要直接写下 `JSContext === Realm`：

- `JSContext` 是 JavaScriptCore 的宿主 API 抽象；
- Realm 是 ECMAScript 规范概念；
- VM、线程、GC 和跨 Context 传值规则由 JavaScriptCore API 进一步规定。

类比是入口，不是结论。

## 二、JavaScriptCore 的三层对象

### 1. `JSVirtualMachine`：执行资源与内存边界

`JSVirtualMachine` 表示一套自包含的 JavaScript 执行资源。多个 `JSContext` 可以属于同一个 VM。

同一 VM 内：

- Context 可以共享 VM 的底层资源；
- `JSValue` 可以传给同一 VM 的其他 Context；
- JavaScript 执行在同一时刻会被串行化。

不同 VM 之间：

- JavaScript 值不能直接传递；
- GC 和对象图彼此隔离；
- 可以把数据编码为字符串、Data 或普通 Swift 值，再通过消息传递；
- 需要并发执行 JavaScript 时，应使用不同 VM。

Apple 当前文档的准确说法是：JavaScriptCore API 是线程安全的，可以从不同线程创建值或执行脚本；但是其他试图使用同一 VM 的线程必须等待。它并不是“一个 VM 永久绑定一个原生线程”。  
参考：[JSVirtualMachine](https://developer.apple.com/documentation/javascriptcore/jsvirtualmachine)

对前端工程师来说，它更接近：

```text
一个只能串行执行任务、内部拥有独立对象图的 Worker Runtime
```

而不是：

```text
一个 VM = 一个固定 pthread
```

### 2. `JSContext`：一次执行所需的全局环境

最小示例：

```swift
import JavaScriptCore

let virtualMachine = JSVirtualMachine()
let context = JSContext(virtualMachine: virtualMachine)!

let result = context.evaluateScript("""
const unitPrice = 199;
const count = 3;
unitPrice * count;
""")

print(result?.toInt32() ?? 0) // 597
```

需要注意两个细节。

第一，`evaluateScript` 是 `JSContext` 的方法，不是 `JSValue` 的方法。它返回脚本生成的最后一个 JavaScript 值；脚本也可能返回 `undefined`。  
参考：[JSContext.evaluateScript](https://developer.apple.com/documentation/javascriptcore/jscontext/evaluatescript(_:))

第二，执行失败不要只判断返回值。为 Context 设置统一异常处理：

```swift
context.exceptionHandler = { _, exception in
    print("JavaScript error:", exception?.toString() ?? "unknown")
}
```

生产项目还应给 Context 设置可识别名称和脚本 Source URL，方便 Safari Web Inspector 定位异常来源。

### 3. `JSValue`：带有 Context 身份的 JavaScript 值

`JSValue` 不是简单的 JSON 包装器。它代表某个 Context 中的 JavaScript 值，并强引用所在 Context。

常用能力：

```swift
let user = context.evaluateScript("""
({
  id: 42,
  name: "Ada",
  tags: ["runtime", "bridge"]
})
""")!

let name = user.forProperty("name")?.toString()
let tags = user.forProperty("tags")?.toArray() as? [String]
```

它还能代表函数：

```swift
context.evaluateScript("""
function formatPrice(cents) {
  return `¥${(cents / 100).toFixed(2)}`;
}
""")

let function = context.objectForKeyedSubscript("formatPrice")
let formatted = function?.call(withArguments: [1999]).toString()
```

`JSValue` 与 Context、VM 存在身份关系：

- 不能把 VM A 创建的值传给 VM B；
- 长期保存一个 `JSValue`，也会让它所在的 Context 继续存活；
- 原生对象与 JSValue 互相强引用时可能形成跨 GC/ARC 的循环。

## 三、Swift 与 JavaScript 怎样互相调用

### 1. Swift 调 JavaScript

Swift 调 JavaScript 常见三种方式：

1. `evaluateScript` 执行一段脚本；
2. 从全局对象读取函数，再用 `call(withArguments:)` 调用；
3. 在一个 JS 对象上用 `invokeMethod` 调用具名方法。

生产代码优先选择第二种：先加载固定脚本，再调用稳定函数入口。持续拼接 JavaScript 字符串会带来转义、注入、调试和类型问题。

不要这样传业务字符串：

```swift
// 错误示例：name 中的引号会破坏脚本，也可能造成代码注入。
context.evaluateScript("renderUser('\(name)')")
```

应该把值作为参数传递：

```swift
let renderUser = context.objectForKeyedSubscript("renderUser")
renderUser?.call(withArguments: [["name": name]])
```

### 2. JavaScript 调 Swift Closure

Swift Closure 可以转换成 Objective-C Block，再作为 JavaScript Function 暴露：

```swift
let nativeLog: @convention(block) (String) -> Void = { message in
    print("[JavaScript]", message)
}

context.setObject(
    nativeLog,
    forKeyedSubscript: "nativeLog" as NSString
)

context.evaluateScript("nativeLog('hello from JavaScript')")
```

显式写出 `@convention(block)` 很重要：这里的互操作依赖 Objective-C Block ABI，而不是任意 Swift Closure 都天然能成为 JavaScript 函数。

适合 Closure 的场景：

- 能力很少；
- 参数简单；
- 生命周期和 Context 一致；
- 不需要暴露复杂对象模型。

### 3. 通过 `JSExport` 暴露对象

能力较多时，可以定义导出协议：

```swift
import JavaScriptCore

@objc
protocol NativeConsoleExport: JSExport {
    func log(_ message: String)
}

@objcMembers
final class NativeConsole: NSObject, NativeConsoleExport {
    func log(_ message: String) {
        print("[JavaScript]", message)
    }
}

context.setObject(
    NativeConsole(),
    forKeyedSubscript: "nativeConsole" as NSString
)
```

为什么写的是 Swift，代码里却出现 `@objc`、`NSObject`？

因为 JavaScriptCore 的高级对象导出机制建立在 Objective-C Runtime 可见性之上。Swift 是现代 iOS 业务开发的主语言，但跨语言动态调用仍需要一套运行时可以发现的方法签名。这正是今天仍要理解 Objective-C 边界的典型场景。

工程上不要导出一个无所不能的 `AppService`。按能力拆分：

```text
AnalyticsCapability
NavigationCapability
ClipboardCapability
DeviceInfoCapability
```

每项能力独立授权、记录和测试。

## 四、ARC 与 GC 相遇时，谁释放谁

Swift/Objective-C 对象主要由 ARC 管理；JavaScript 对象由 GC 管理。两套系统单独看都很清晰，跨边界后可能出现这样的对象图：

```mermaid
flowchart LR
    Context["JSContext"] --> Native["导出的 Swift 对象"]
    Native --> Value["保存的 JSValue"]
    Value --> Context
```

这里形成了强引用环：

- Context 持有导出的 Native 对象；
- Native 对象持有 JSValue；
- JSValue 强引用 Context。

如果 Native 对象需要保存 JavaScript 回调，应使用 `JSManagedValue`，并向 VM 描述原生所有权关系：

```swift
final class CallbackOwner: NSObject {
    private var callback: JSManagedValue?

    func store(_ value: JSValue, in machine: JSVirtualMachine) {
        let managed = JSManagedValue(value: value)
        callback = managed
        machine.addManagedReference(managed, withOwner: self)
    }
}
```

完整实现还要在所有者生命周期结束时移除 managed reference。关键不是背 API，而是记住：

> 跨 ARC 和 GC 保存引用时，必须把对象图告诉双方，不能假设其中一套回收器能看懂另一套的强引用。

## 五、为什么 WKWebView 不能直接使用页面的 `JSContext`

很多旧 Hybrid 资料会在 WebView 与 JavaScriptCore 之间直接画一条线，仿佛拿到页面 Context 就能调用。这不符合现代 WKWebView 的进程模型。

WKWebView 页面运行在 WebKit 管理的 WebContent 进程中；你的 Swift 代码在 App 进程。进程隔离带来安全性和稳定性，同时意味着：

- App 不能直接获得页面 JavaScript 堆里的 `JSValue`；
- App 与页面通过序列化消息通信；
- 页面销毁、导航和进程终止都会使在途请求失效。

现代桥接通常使用：

```text
JavaScript
  → window.webkit.messageHandlers.<name>.postMessage(payload)
  → WKUserContentController
  → WKScriptMessageHandler / WKScriptMessageHandlerWithReply
  → Swift
```

Swift 侧最小接收器：

```swift
import WebKit

final class MessageHandler: NSObject, WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == "nativeBridge",
              let body = message.body as? [String: Any]
        else {
            return
        }

        print(body)
    }
}
```

对于需要原生直接返回结果的调用，可以使用带 Reply 的消息处理协议；对于复杂、需要取消和超时的调用，也可以建立自己的 Promise 映射。

不要使用 `prompt` 拦截充当现代通用 Bridge。它把 UI 对话框语义滥用为 RPC 通道，难以处理并发、类型、超时和 Content World 隔离。

参考：

- [WKScriptMessage](https://developer.apple.com/documentation/webkit/wkscriptmessage)
- [WebKit 多进程架构](https://docs.webkit.org/Deep%20Dive/Architecture/WebKit2.html)

## 六、Bridge 首先是协议，其次才是调用

把 Bridge 当成 RPC，可以得到一个更可靠的模型。

### 1. 请求和响应

```typescript
interface BridgeRequest<P = unknown> {
  id: string
  protocolVersion: 1
  method: string
  payload: P
}

interface BridgeResponse<R = unknown> {
  id: string
  result: R | null
  error: {
    code: string
    message: string
  } | null
}
```

最少要有：

| 字段 | 作用 |
| --- | --- |
| `id` | 并发调用时匹配请求和响应 |
| `protocolVersion` | 判断双方能否理解同一协议 |
| `method` | 在能力白名单中路由 |
| `payload` | 可序列化输入 |
| `result/error` | 保证调用只有一个明确终态 |

### 2. 调用状态机

```mermaid
stateDiagram-v2
    [*] --> Pending
    Pending --> Resolved: 收到成功响应
    Pending --> Rejected: 收到业务或原生错误
    Pending --> TimedOut: 超过截止时间
    Pending --> Cancelled: 页面销毁或主动取消
    Resolved --> [*]
    Rejected --> [*]
    TimedOut --> [*]
    Cancelled --> [*]
```

同一个请求不能既成功又失败，也不能在超时后再次触发业务回调。Native 侧和 JavaScript 侧都应删除已完成的 Pending 记录。

### 3. 错误需要分层

建议区分：

- `INVALID_REQUEST`：无法解码或字段不合法；
- `METHOD_NOT_FOUND`：不在能力白名单；
- `INVALID_ARGUMENT`：方法存在，但参数不符合契约；
- `PERMISSION_DENIED`：页面或业务没有能力权限；
- `NATIVE_FAILURE`：系统 API 调用失败；
- `TIMEOUT`：没有在截止时间内完成；
- `CONTEXT_DESTROYED`：导航或页面销毁。

把所有错误都转成字符串，会让监控、重试和用户提示无法分工。

## 七、JavaScriptCore、WKWebView 与跨端引擎怎么选

| 场景 | 适合的运行时 |
| --- | --- |
| 执行少量规则、表达式或离线脚本 | JavaScriptCore |
| 展示完整 Web 内容并与 App 通信 | WKWebView |
| 使用 React Native 构建跨端 UI | React Native 自身运行时与架构 |
| 纯原生界面中嵌入一块 Web 业务 | WKWebView + 受控 Bridge |

React Native 的历史版本可以使用 JavaScriptCore，但从 React Native 0.70 起 Hermes 成为默认 JavaScript 引擎；现代新架构围绕 JSI、Fabric 和 TurboModules 展开，不能继续用“React Native 就是 JavaScriptCore + JSON Bridge”解释。  
参考：[Hermes as the Default](https://reactnative.dev/blog/2022/07/08/hermes-as-the-default)、[React Native New Architecture](https://reactnative.dev/architecture/landing-page)

选运行时首先看你需要哪种宿主能力，不要只比较 JavaScript 引擎跑一个循环的成绩。

## 八、最小可运行实验

实验目录：[Examples/JavaScriptBridge](./Examples/JavaScriptBridge/)

运行 `JavaScriptBridge` Target 后：

1. 点击“运行双向调用”；
2. Swift 在 `JSContext` 中执行脚本；
3. JavaScript 构造带 UUID 的请求；
4. `nativeCall` 把 JSON 交给 Swift；
5. Swift 校验 method，读取 `UIDevice` 信息；
6. Swift 返回结构化响应；
7. JavaScript 解析结果并生成最终字符串。

再点击“触发 JavaScript 异常”，观察异常统一进入 `exceptionHandler`。

实验刻意把 `JavaScriptRuntime` 收敛到 `MainActor`。这不是说 JavaScriptCore 只能运行在主线程，而是明确当前对象的线程契约。生产项目如果执行重计算，应创建后台队列拥有的独立 VM，不要把同一个 Context 在多个执行器之间随意搬运。

## 九、常见误区与过期知识

### 误区 1：所有 iOS JavaScript 都运行在 JavaScriptCore.framework

Safari/WKWebView 使用 WebKit 的 JavaScriptCore，但 App 通过 `JavaScriptCore.framework` 创建的 Context、WKWebView 页面环境、React Native 的 Hermes 是不同宿主边界。

### 误区 2：同一个 VM 可以通过多线程并行执行

API 线程安全不等于同一 VM 并行。相同 VM 的其他调用会等待。并发执行需要独立 VM 和消息传值。

### 误区 3：`JSValue` 负责执行脚本

执行脚本的是 `JSContext.evaluateScript`；`JSValue` 表示执行环境中的值并提供读取、转换和函数调用能力。

### 误区 4：WKWebView Bridge 就是拿到 `JSContext`

WKWebView 是进程隔离的 Web 容器，核心通信模型是序列化消息，不是共享对象引用。

### 误区 5：能暴露的方法越多，Bridge 越强

暴露面越大，兼容、权限、审核和攻击面越大。Bridge 的质量体现在协议稳定和能力最小化，而不是“Native API 全映射”。

## 十、工程实践清单

- 每个请求有唯一 ID 和协议版本；
- 方法和参数都有白名单与 Schema；
- 成功、失败、超时、取消只有一个终态；
- 页面导航或销毁时拒绝所有 Pending 请求；
- 不用脚本字符串拼接传业务数据；
- 给 Context 和脚本设置可调试名称；
- 统一收集 JavaScript 异常和 Native 错误；
- 明确 Context 的执行器，不在多个线程间随意共享；
- 长期保存 JSValue 时检查 ARC/GC 环；
- 高风险能力按页面来源、用户状态和业务域授权；
- Bridge 日志脱敏，不能记录 Token、身份证、支付信息等敏感数据。

## 小结

JavaScriptCore 给 Swift 提供了嵌入 JavaScript 的能力；WKWebView 给 App 提供了完整 Web 容器。它们都可以让 JavaScript 与原生协作，但一个是同进程嵌入式运行时，一个是跨进程 Web 内容通信。

真正可靠的 Bridge 需要四个模型：

1. **运行时模型**：VM、Context、线程和进程边界；
2. **值与生命周期模型**：转换、Context 身份、ARC 与 GC；
3. **协议模型**：ID、版本、方法、结果和错误；
4. **能力模型**：白名单、权限、审计和最小暴露。

理解这四层以后，你学任何 Hybrid 或跨端框架，都不会只停留在“怎样调通一个方法”。

## 检查题

1. 为什么 `JSContext` 可以帮助理解 Realm，但两者不能画等号？
2. JavaScriptCore API 线程安全，为什么同一 VM 仍不能并行执行两段脚本？
3. Native 对象保存 JSValue 时，引用环是怎样形成的？
4. WKWebView 页面为什么不能直接把一个 JavaScript 对象引用传给 Swift？
5. 如果用户离开页面，Bridge 中尚未完成的 Promise 应进入什么状态？
6. `METHOD_NOT_FOUND` 和 `PERMISSION_DENIED` 为什么不能合成一个错误？

## 延伸资料

- [Apple：JavaScriptCore](https://developer.apple.com/documentation/javascriptcore)
- [Apple：JSVirtualMachine](https://developer.apple.com/documentation/javascriptcore/jsvirtualmachine)
- [Apple：JSValue](https://developer.apple.com/documentation/javascriptcore/jsvalue)
- [Apple：WKScriptMessage](https://developer.apple.com/documentation/webkit/wkscriptmessage)
- [WebKit：JavaScriptCore 架构](https://docs.webkit.org/Deep%20Dive/JSC/JavaScriptCore.html)
- [WebKit：WebKit2 多进程架构](https://docs.webkit.org/Deep%20Dive/Architecture/WebKit2.html)
- [React Native：Bundled Hermes](https://reactnative.dev/architecture/bundled-hermes)

