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

本课程生成时，系统的 active developer directory 指向 Command Line Tools；但本机同时安装了 Xcode 26.6。验证脚本会优先发现 `/Applications/Xcode.app`，并只为当前命令设置 `DEVELOPER_DIR`，不修改系统全局选择。

自动验证覆盖：

- 使用 Swift 6.3.1 编译并运行 Bridge 与 SDUI 两组纯 Foundation 行为测试；
- 使用 Swift Parser 解析五个 Target 的全部 Swift 源码；
- 使用 XcodeGen 解析 `project.yml` 并生成包含五个 Target 的工程；
- 在发现完整 Xcode 时，用 iOS Simulator SDK 编译并链接五个 Target；
- 检查文章结构、内部链接、占位内容和高风险绝对化表述。

在仓库根目录可以重复运行：

```bash
./端工程师/原生与前端共舞/scripts/verify-course.sh
```

本课程在 **2026-07-26** 已使用 Xcode 26.6、iOS Simulator SDK 26.5 和 Swift 6 模式完成五个 Target 的 Debug 构建。你也可以在 `Examples` 目录单独重复：

```bash
xcodegen generate

for scheme in \
  JavaScriptBridge NativeAndWeb SwiftUILayout \
  RenderingDiagnostics ServerDrivenUI; do
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild \
    -project NativeWebLabs.xcodeproj \
    -scheme "$scheme" \
    -destination 'generic/platform=iOS Simulator' \
    CODE_SIGNING_ALLOWED=NO \
    build
done
```

如果机器没有完整 Xcode，统一脚本会明确输出 `Skipped iOS build`，其余模型、语法、结构和链接检查仍会执行。Parser 验证只能确认语法，不能替代 iOS SDK 构建。

## 实验方法

建议每次先读正文，再运行“问题版”，观察现象，最后切换到“修复版”。性能实验的绝对耗时会随设备、系统和构建模式变化，课程只要求观察调用链与相对变化。
