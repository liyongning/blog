# 配套实验

这里有五个小型 iOS 实验，分别对应《原生与前端共舞》的五讲。XcodeGen 把它们放在同一个工程里，每个目录仍是独立的 App Target，互相不会偷偷依赖。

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

工程打开后，在 Xcode 顶部选择 Scheme 和 Simulator：

- `JavaScriptBridge`
- `NativeAndWeb`
- `SwiftUILayout`
- `RenderingDiagnostics`
- `ServerDrivenUI`

## 当前自动验证范围

编写课程时，系统的 active developer directory 指向 Command Line Tools，不过机器上也装了 Xcode 26.6。验证脚本会寻找 `/Applications/Xcode.app`，只在当前命令中设置 `DEVELOPER_DIR`，不会改动系统配置。

脚本会做这些检查：

- 使用 Swift 6.3.1 编译并运行 Bridge 与 SDUI 两组纯 Foundation 行为测试；
- 使用 Swift Parser 解析五个 Target 的全部 Swift 源码；
- 使用 XcodeGen 解析 `project.yml` 并生成包含五个 Target 的工程；
- 在发现完整 Xcode 时，用 iOS Simulator SDK 编译并链接五个 Target；
- 检查文章结构、内部链接、占位内容和高风险绝对化表述。

在仓库根目录运行：

```bash
./端工程师/原生与前端共舞/scripts/verify-course.sh
```

2026-07-26，五个 Target 已在 Xcode 26.6、iOS Simulator SDK 26.5 和 Swift 6 模式下完成 Debug 构建。要单独复现这一步，在 `Examples` 目录运行：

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

机器上找不到完整 Xcode 时，脚本会输出 `Skipped iOS build`，然后继续检查模型、语法、文章结构和链接。Parser 只能检查 Swift 语法，不能代替 iOS SDK 编译。

## 实验方法

建议先读正文，再运行“问题版”，看到现象后切到“修复版”。性能实验的秒数会随设备、系统和构建模式变化，别拿它当跑分；比较调用链和前后差异更有用。
