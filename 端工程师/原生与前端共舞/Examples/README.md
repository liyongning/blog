# 配套实验

这里包含《原生与前端共舞》五讲对应的最小 iOS 实验。它们由一个 XcodeGen 工程组织，每个目录对应一个独立 App Target。

## 环境

- Swift 6
- iOS 18+
- XcodeGen
- 完整 Xcode 与 iOS SDK（实际构建和运行需要）

## 生成工程

在仓库根目录执行：

```bash
cd 端工程师/原生与前端共舞/Examples
xcodegen generate
open NativeWebLabs.xcodeproj
```

然后在 Xcode 顶部选择对应 Scheme 与 Simulator：

- `JavaScriptBridge`
- `NativeAndWeb`
- `SwiftUILayout`
- `RenderingDiagnostics`
- `ServerDrivenUI`

## 当前自动验证范围

本课程生成时，机器只有 Apple Swift 命令行工具，active developer directory 指向 Command Line Tools，而不是完整 Xcode。因此自动验证覆盖：

- 使用 Swift 6.3.1 对纯 Foundation 模型进行编译和行为测试；
- 使用 XcodeGen 解析 `project.yml` 并生成包含五个 Target 的工程；
- 检查文章结构、内部链接、占位内容和高风险绝对化表述。

完整的 iOS Simulator 构建必须在安装并选择 Xcode 后执行，最终验证章节会给出命令。

## 实验方法

建议每次先读正文，再运行“问题版”，观察现象，最后切换到“修复版”。性能实验的绝对耗时会随设备、系统和构建模式变化，课程只要求观察调用链与相对变化。

