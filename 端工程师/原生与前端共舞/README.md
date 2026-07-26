# 原生与前端共舞：前端专家的端工程进阶课

这套课程写给已经熟悉 JavaScript、TypeScript、React/Vue 和浏览器原理，正在向 iOS、跨端与完整端工程方向转型的前端工程师。

它不是一份 Swift API 清单，也不试图证明某个框架是“最终答案”。五讲围绕一条更稳定的主线展开：

```text
运行时桥接 → 跨端边界 → 声明式 UI → 渲染性能 → 动态化治理
```

## 你需要具备什么

阅读前，你最好已经理解：

- JavaScript 执行上下文、事件循环和垃圾回收；
- DOM、CSSOM、布局、绘制与合成；
- React 或 Vue 的组件、状态和更新机制；
- TypeScript 的类型、泛型和 `async/await`；
- 基本的 Swift 语法。不了解时可以先阅读同目录下的《swift 入门》。

不要求你提前掌握 Objective-C、UIKit、SwiftUI 或 Xcode 工程结构。首次出现的端侧概念会先与前端概念建立联系，再说明两者不能等同的地方。

## 阅读约定

正文会有意区分三类信息：

- **稳定原理**：更新频率较低，例如执行环境隔离、声明式 UI、帧预算和协议演进。
- **当前实现**：与版本相关，例如 React Native 的 Fabric、Flutter 的 Impeller。
- **工程判断**：取决于团队和业务，需要结合上下文采用，而不是直接复制结论。

示例以 Swift 为主。JavaScript/TypeScript 用于协议和前端对照；Objective-C 或 Objective-C++ 只在 Runtime、C++ 引擎边界和存量工程迁移处出现。

## 五讲目录

1. [Swift 与 JavaScript 如何双向通信](./01-Swift与JavaScript双向通信.md)  
   建立 JavaScriptCore 与 WKWebView Bridge 的完整模型。
2. [跨端不是二选一：建立技术选型坐标系](./02-跨端技术选型.md)  
   理解 React Native、Flutter、Kotlin Multiplatform、WebView 与纯原生分别复用了什么。
3. [从 DOM、Flexbox 到 SwiftUI](./03-从Flexbox到SwiftUI.md)  
   掌握声明式 UI、状态、身份和端侧布局协商。
4. [一帧是怎样产生的：端侧渲染全景](./04-端侧渲染全景.md)  
   串起浏览器、iOS、React Native 与 Flutter 的渲染管线。
5. [动态化的边界：Server-Driven UI 与合规](./05-动态化与合规边界.md)  
   把技术可行性、审核合规性和安全治理分开处理。

## 配套实验

[Examples](./Examples/README.md) 中包含五个独立 iOS App Target：

| Target | 验证的问题 |
| --- | --- |
| `JavaScriptBridge` | JavaScript 如何通过结构化协议调用 Swift |
| `NativeAndWeb` | 数据复用、UI 复用和渲染复用为什么不是一回事 |
| `SwiftUILayout` | 状态、身份和 Layout 如何共同决定界面 |
| `RenderingDiagnostics` | 主线程工作和复杂布局怎样造成掉帧 |
| `ServerDrivenUI` | 如何用白名单 Schema 实现可控动态页面 |

五个实验互不依赖，但采用相近的命名和错误处理方式。你可以单独运行，也可以把其中的 Bridge、Web 容器和 SDUI 组合成一个小型 Hybrid App。

## 术语速查

| 术语 | 在本课程中的含义 |
| --- | --- |
| Bridge | 两个运行时或语言边界之间的协议层，不只是一个函数回调 |
| Realm | 一组 JavaScript 全局对象与内建对象组成的执行领域 |
| Host Object | 由宿主提供、暴露给 JavaScript 的对象 |
| Mount | 把框架计算出的 UI 变更落实到平台视图或渲染对象 |
| SDUI | Server-Driven UI，服务端下发布局数据，客户端用已有组件解释 |
| fail closed | 无法确认输入合法时拒绝执行，而不是猜测或降级执行未知能力 |
| Kill Switch | 发现问题后由服务端快速关闭某项已内置能力的开关 |

## 资料与版本

课程最后校验日期：**2026-07-26**。

版本敏感内容优先引用 Apple、WebKit、React Native、Flutter、Swift 和 LLVM 官方资料。框架会继续演进，因此阅读时应把文章中的版本号视为“判断当前实现的坐标”，不要把它们当作稳定原理本身。

