# 第三讲｜从 DOM、Flexbox 到 SwiftUI：声明式 UI 的共同原理

> 本讲标记：  
> **稳定原理**：`UI = f(state)`、身份决定状态寿命、布局是约束协商。  
> **当前实现**：SwiftUI Observation、Result Builder、Layout Protocol。  
> **工程判断**：SwiftUI 与 UIKit 应按页面和能力渐进组合。

## 本讲要解决的问题

前端工程师第一次看到 SwiftUI，多半会觉得眼熟：

```swift
struct ProfileView: View {
    let user: User

    var body: some View {
        VStack {
            Text(user.name)
            Text(user.bio)
        }
    }
}
```

它像 JSX，也像 Vue Template：

- 通过嵌套结构描述 UI；
- 数据改变后框架更新界面；
- 组件可以组合；
- Modifier 看起来像链式 CSS。

熟悉感能帮你迅速上手，也会悄悄挖坑：

- SwiftUI View 是不是虚拟 DOM 节点？
- `body` 重新执行是不是重建全部真实视图？
- `@State` 是不是 React `useState`？
- `VStack` 是不是 `flex-direction: column`？
- Preview 是不是 Flutter/前端意义上的 Hot Reload？

这讲从布局说起，重点看三件事：View 这种值到底描述了什么，Identity 为什么会影响状态寿命，以及父子 View 怎样协商尺寸。

## 一、从命令式布局到约束系统

### 1. Frame：直接给出最终几何结果

最直接的 UIKit 布局：

```swift
titleLabel.frame = CGRect(x: 16, y: 24, width: 200, height: 32)
```

这有点像绝对定位：父级或控制器直接给出子视图的坐标和尺寸。写起来简单，结果也好预测。环境一变，重新计算的活就全落在业务代码上：

- 屏幕尺寸；
- 横竖屏；
- Dynamic Type；
- 多语言文本；
- Safe Area；
- 键盘和多任务窗口；
- 内容本身的固有尺寸。

### 2. Auto Layout：声明关系而非结果

Auto Layout 不直接写“按钮宽 200”，而是声明关系：

```swift
NSLayoutConstraint.activate([
    button.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
    button.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
    button.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12)
])
```

系统求解这些等式和不等式，再得出几何结果。我们写的是视图之间的关系，屏幕和内容变化由求解器处理。

可以类比 CSS Constraint：

```css
button {
  margin-inline: 16px;
  margin-top: 12px;
}
```

但两者机制不同：

- CSS 有格式化上下文、正常流、Flex/Grid 等布局算法；
- Auto Layout 是约束求解系统；
- CSS 规则由浏览器按层叠和继承计算；
- Auto Layout 约束直接连接布局对象和 Anchor。

### 3. UIStackView：从两两约束到容器规则

Auto Layout 很擅长表达关系，但一组同类视图如果都手写两两约束，会显得冗长。UIStackView 提供轴、间距、对齐和分布规则：

```swift
let stack = UIStackView(arrangedSubviews: [avatar, nameLabel, badge])
stack.axis = .horizontal
stack.alignment = .center
stack.spacing = 8
```

它和 Flexbox 在使用直觉上接近：

| UIStackView | Flexbox |
| --- | --- |
| `axis` | `flex-direction` |
| `alignment` | `align-items` |
| `distribution` | `justify-content` 的部分场景 |
| `spacing` | `gap` |

但 UIStackView 不是浏览器 Flexbox 的完整移植，它仍运行在 UIKit/Auto Layout 体系里，也没有 CSS 中全部的换行、基线、收缩和增长算法。

## 二、声明式 UI：描述结果，不手写每一步变更

### 1. `UI = f(state)`

命令式 UI 的典型写法：

```swift
func update(user: User?) {
    if let user {
        nameLabel.text = user.name
        nameLabel.isHidden = false
        emptyView.isHidden = true
    } else {
        nameLabel.isHidden = true
        emptyView.isHidden = false
    }
}
```

状态越多，变更路径越多：

```text
loading → success
loading → error
success → empty
error → retrying
```

每条路径都要把旧 UI 改成新 UI。如果忘记重置一个属性，就出现“复用脏状态”。

声明式 UI 改为描述某个状态下应有的结果：

```swift
@ViewBuilder
func content(for state: LoadState) -> some View {
    switch state {
    case .loading:
        ProgressView()
    case let .success(user):
        ProfileView(user: user)
    case .empty:
        ContentUnavailableView("没有数据", systemImage: "tray")
    case let .failure(message):
        ErrorView(message: message)
    }
}
```

框架拿到新描述后，计算怎样从上一个状态过渡过来。前端和现代端 UI 都在使用这个模型：

```text
UI = f(state)
```

### 2. 声明式不等于“免费”

框架仍然要做：

- 判断哪些描述对应同一个界面元素；
- 建立状态依赖；
- 计算需要更新的子树；
- 布局；
- 生成绘制或平台视图变更；
- 合并动画 Transaction。

声明式 API 省掉了手写变更步骤，更新工作本身还在。Identity 不稳定、依赖读得太宽、布局反复测量，照样会让页面变慢。

## 三、Result Builder：为什么 Swift 能写出 UI DSL

早期资料把这项语言特性称为 Function Builder，后来正式定名为 Result Builder。

一个 Result Builder 会把闭包里的多条表达式转换成编译器调用：

```swift
VStack {
    Text("Runtime")
    Text("Rendering")
}
```

可以建立这样的近似理解：

```swift
VStack(
    content: ViewBuilder.buildBlock(
        Text("Runtime"),
        Text("Rendering")
    )
)
```

真实转换还包含 `buildEither`、`buildOptional`、`buildArray` 等，用来支持条件和有限形式的控制流。

它与 JSX 的重要区别：

- JSX 通常由 Babel/TypeScript 转换成函数调用；
- Swift Result Builder 是语言类型系统中的编译期变换；
- SwiftUI 组件组合会产生具体的泛型类型；
- `some View` 隐藏复杂返回类型，但编译器仍进行静态检查。

Result Builder 不负责布局和状态更新。它只负责把这段嵌套声明编译成结构化值，后面的工作交给 SwiftUI。

参考：[Write a DSL in Swift using result builders](https://developer.apple.com/videos/play/wwdc2021/10253/)

## 四、SwiftUI View 不是虚拟 DOM 节点

### 1. View 是短生命周期的值

SwiftUI 的 View 通常是 Struct：

```swift
struct CounterView: View {
    @State private var count = 0

    var body: some View {
        Button("Count: \(count)") {
            count += 1
        }
    }
}
```

当依赖变化时，框架可以重新创建 `CounterView` 值并访问 `body`。这个值不是长期驻留的屏幕对象。

Apple 用三个词解释这套模型：

- Identity；
- Lifetime；
- Dependencies。

View Value 可以短暂创建和销毁；框架根据 Identity 判断多次计算中的描述是不是“同一个 View”。状态存储跟随 Identity 的 Lifetime，而不是跟随某次 Struct 实例。  
参考：[Demystify SwiftUI](https://developer.apple.com/videos/play/wwdc2021/10022/)

### 2. 为什么不能直接套虚拟 DOM

相似点：

- 都用轻量描述表达界面；
- 都根据前后状态决定需要更新什么；
- 列表都需要稳定 Key/Identity；
- 组件重新执行不等于重建全部屏幕对象。

不同点：

- React Element 是 JavaScript 对象；SwiftUI View 是静态类型的 Swift 值；
- React Reconciler 的 Fiber 是明确的内部工作单元；SwiftUI 内部依赖图不是公开虚拟 DOM API；
- Web 最终更新 DOM；SwiftUI 最终接入 UIKit/AppKit/Core Animation 等平台机制；
- SwiftUI 的类型身份和结构身份参与更深。

把 SwiftUI 和虚拟 DOM 放在一起类比没有问题，前提是到这里就停。再往下讨论类型、宿主和布局时，两套实现已经走上不同的路。

## 五、Identity 决定状态寿命

### 1. 结构身份

```swift
if isLoggedIn {
    ProfileView()
} else {
    LoginView()
}
```

两个分支在结构上是不同身份。条件切换时，一个 View Lifetime 结束，另一个开始。

有时两个分支看起来只差 Modifier：

```swift
if isEnabled {
    Label("同步", systemImage: "arrow.triangle.2.circlepath")
        .foregroundStyle(.primary)
} else {
    Label("同步", systemImage: "arrow.triangle.2.circlepath")
        .foregroundStyle(.secondary)
}
```

更稳定的表达是保留同一结构，把差异放进值：

```swift
Label("同步", systemImage: "arrow.triangle.2.circlepath")
    .foregroundStyle(isEnabled ? .primary : .secondary)
```

### 2. 显式身份

列表需要知道每条数据是谁：

```swift
struct Task: Identifiable {
    let id: UUID
    var title: String
}

ForEach(tasks) { task in
    TaskRow(task: task)
}
```

常见错误是用数组索引充当业务身份：

```swift
ForEach(Array(tasks.enumerated()), id: \.offset) { _, task in
    TaskRow(task: task)
}
```

删除第一项后，后面所有元素都占用了前一个位置身份。如果 Row 内有 `@State`、焦点、动画或异步任务，这些状态可能跟着位置走到错误数据上。

这和 React 列表使用数组 index 作为 `key` 的问题很像。内部机制不同，规矩却一样：Key/Identity 要对应业务实体，不能只表示它眼下排在第几个。

### 3. 不要在 getter 中生成 UUID

```swift
// 错误：每次读取都产生新身份。
var id: UUID { UUID() }
```

这会让框架认为每次更新都是新元素，状态和更新优化都无法延续。

## 六、State、Observation 与依赖范围

### 1. `@State` 存储属于 View Identity

`@State` 不是存在当前 View Struct 里的普通字段。SwiftUI 根据 View Identity 管理它的持久存储。

适合：

- 当前组件拥有的小型 UI 状态；
- 开关、选择、临时输入；
- 当前 Identity 结束时可以一起释放的数据。

不适合：

- 跨页面共享业务状态；
- 数据库或网络客户端；
- 必须独立于 View Lifetime 的服务对象。

### 2. `@Observable` 按属性访问形成依赖

现代 Observation：

```swift
import Observation

@Observable
final class ProfileStore {
    var name = ""
    var avatarURL: URL?
    var unreadCount = 0
}
```

SwiftUI 观察 `body` 实际读取的属性。只读取 `name` 的 View 不需要因为 `unreadCount` 变化而更新。

这与 Vue 3 Proxy/Effect 的“读取时收集依赖”在思想上很接近。但实现不同：

- Swift `@Observable` 是 Macro 在编译期生成 Observation 支持；
- Vue 依赖 JavaScript Proxy 与运行时 Effect；
- SwiftUI 还把 Identity、Lifetime 和 Transaction 纳入更新。

参考：

- [Apple Observation](https://developer.apple.com/documentation/observation)
- [Migrating to the Observable macro](https://developer.apple.com/documentation/swiftui/migrating-from-the-observable-object-protocol-to-the-observable-macro)

### 3. 缩小依赖就是缩小更新面

别让根 View 一口气读取大 Store 的全部属性，再把值逐层往下传。把模型和 View 拆小，每个 View 只读自己用到的字段。

这和前端状态管理的 Selector 原则相同：订阅越粗，更新范围越难控制。

## 七、SwiftUI 布局不是 CSS Flexbox

### 1. 父级提出 Proposal

SwiftUI 布局可以概括为：

1. 父容器向子 View 提出建议尺寸；
2. 子 View 根据内容和建议返回自己的尺寸；
3. 父容器根据所有响应确定位置；
4. 父容器放置子 View。

它不是简单的“父级算完所有子级 frame”。子级对建议有回应能力。

例如 Text 面对不同宽度 Proposal：

- 宽度充足时一行；
- 宽度较小时换行并增加高度；
- 固定尺寸或 Layout Priority 会改变协商。

### 2. `Layout` Protocol

自定义容器实现两个核心方法：

```swift
struct FlowLayout: Layout {
    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        // 测量并返回容器尺寸
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        // 放置 LayoutSubview Proxy
    }
}
```

传进来的是一组 `LayoutSubview` Proxy，不是可直接修改的子 View。
参考：[Apple Layout Protocol](https://developer.apple.com/documentation/swiftui/layout)

### 3. 与 Flexbox 的相似和差异

相似：

- 都由容器管理一组子项；
- 都响应可用空间；
- 都可以表达轴、间距、对齐和换行；
- 内容尺寸会参与最终结果。

差异：

- Flexbox 是 CSS 规范定义的完整算法，包含 grow、shrink、basis、line 等；
- SwiftUI Stack/Layout 使用 Proposal/Response 模型；
- Modifier 的顺序会构建不同包装层；
- SwiftUI 没有把 CSS 层叠、继承和布局上下文一起搬过来。

可以借 `VStack` 理解纵向排列，但别把它翻译成 `display: flex; flex-direction: column`。这种翻译一遇到 Proposal、Priority 或 Modifier 就会失灵。

## 八、Modifier 的顺序为什么重要

看两个例子：

```swift
Text("Bridge")
    .padding()
    .background(.blue)
```

```swift
Text("Bridge")
    .background(.blue)
    .padding()
```

第一个先用 Padding 包装 Text，再给包装结果加背景，所以背景包含 Padding。

第二个先给 Text 尺寸加背景，再由外层 Padding 扩大空间，所以背景不覆盖外层 Padding。

把 Modifier 类比 CSS 属性会误导。很多 Modifier 更接近逐层创建包装 View：

```text
Background(
  Padding(
    Text
  )
)
```

这也是 SwiftUI 类型迅速变复杂、需要 `some View` 隐藏返回类型的原因之一。

## 九、SwiftUI 与 React/Vue 更新模型对照

| 问题 | React | Vue 3 | SwiftUI |
| --- | --- | --- | --- |
| UI 描述 | JSX/Element | Template/Render Function | View/Result Builder |
| 状态触发 | setState/Hook/Store | Reactive Effect | State/Observation |
| 身份 | type + key + position | vnode type + key | structural/explicit identity |
| 更新单元 | Fiber/Reconciler | Reactive Effect + VNode patch | dependency graph + View update |
| 最终宿主 | DOM/Native Renderer | DOM/Custom Renderer | Apple 平台 UI/渲染体系 |
| 布局 | CSS | CSS | SwiftUI Layout |

这张表只用来快速找到问题属于哪一类，不表示各列 API 可以逐个翻译。

## 十、SwiftUI 与 UIKit 怎样共存

实际项目很少有机会把 UIKit 一次性重写掉，混用才是常态。

### 1. SwiftUI 中嵌 UIKit

```swift
struct CameraPreview: UIViewRepresentable {
    func makeUIView(context: Context) -> CameraView {
        CameraView()
    }

    func updateUIView(_ view: CameraView, context: Context) {
        // 把新的 SwiftUI 输入同步给 UIKit View
    }
}
```

适合：

- 暂无成熟 SwiftUI 等价物的系统/三方 View；
- 地图、相机、视频、编辑器等复杂 UIKit 组件；
- 渐进迁移旧业务。

### 2. UIKit 中嵌 SwiftUI

```swift
let controller = UIHostingController(
    rootView: ProfileView(user: user)
)
```

适合：

- 在旧 UIKit 导航栈中加入新 SwiftUI 页面；
- 把新组件逐块落地；
- 保留已有生命周期和路由。

混合时重点检查：

- 谁拥有状态；
- 生命周期怎样映射；
- Safe Area、导航和手势由谁负责；
- UIKit Delegate 怎样转成 SwiftUI 数据流；
- 避免两边同时把对方当状态源。

## 十一、Preview 不是通用 Hot Reload 承诺

SwiftUI Preview 可以快速预览和交互，底层可能使用增量构建、动态替换，也可能直接重启预览。它和 Flutter Stateful Hot Reload、前端 HMR 的编译方式不同，状态能否留下也不能一概而论。

工程上不要承诺：

```text
“用了 SwiftUI，改任何代码都能保留状态立即刷新。”
```

更准确的说法：

```text
“SwiftUI 与 Xcode Preview 显著缩短了许多 UI 迭代反馈，但能否增量更新、
是否保留状态取决于改动类型、构建配置和 Preview 状态。”
```

## 十二、最小可运行实验

实验目录：[Examples/SwiftUILayout](./Examples/SwiftUILayout/)

### 1. FlowLayout

实验实现一个会自动换行的 Tag 容器：

1. `sizeThatFits` 获取每个 Subview 的理想尺寸；
2. 根据父级建议宽度计算换行；
3. 返回容器所需尺寸；
4. `placeSubviews` 使用相同规则放置。

这对应前端工程师熟悉的 Flow Layout，但实现使用 SwiftUI Proposal/Response。

### 2. Identity 错位

操作：

1. 保持“稳定 UUID”开启；
2. 点击几个 Tag，让其本地计数不同；
3. 打乱或删除第一项，观察计数仍跟着 Tag；
4. 关闭稳定身份；
5. 重复操作，观察 `@State` 跟着数组位置走。

一轮操作下来，计数究竟跟着 Tag 走还是跟着位置走，会非常直观。

## 十三、常见误区与过期知识

### 误区 1：Function Builder 是当前正式名称

正式语言特性名是 Result Builder。旧文章中的 Function Builder 应按历史名称理解。

### 误区 2：SwiftUI View 就是真实屏幕节点

View Value 是短生命周期描述；Identity、Lifetime 和 Dependency Graph 才决定状态与更新。

### 误区 3：把 SwiftUI 直接叫作 Apple 版虚拟 DOM

二者共享声明式思想和稳定身份原则，但类型系统、内部更新结构、宿主与布局完全不同。

### 误区 4：Preview 等于 Flutter Hot Reload

它们有相似的反馈目标，不同的编译、替换和状态保留语义，不能用同一个承诺描述。

### 误区 5：SwiftUI 会立即替代 UIKit

SwiftUI 是新 App 的优先方向，但 UIKit 仍广泛存在于系统能力、成熟组件和大型存量工程。端工程师要掌握组合边界。

## 工程实践清单

- 数据模型使用稳定业务 ID；
- 避免用 index 作为可增删列表的 Identity；
- `@State` 只保存 View 自己拥有的 UI 状态；
- 业务模型使用 Observation，并缩小属性读取范围；
- 在 `body` 中保持纯描述，避免隐藏副作用；
- 先使用系统 Stack/Grid/Layout，再自定义容器；
- 自定义 Layout 同时考虑测量和放置一致性；
- 理解 Modifier 顺序，而不是把它当 CSS 属性顺序；
- UIKit/SwiftUI 混合时只保留一个状态源；
- Preview 用于反馈，不替代真机、无障碍和性能验证。

## 小结

Frame、Auto Layout 和 SwiftUI 处理布局的出发点不同：

- Frame 直接给出几何结果；
- Auto Layout 声明视图间关系；
- Stack 把一组关系抽象为容器规则；
- SwiftUI 把 UI、状态依赖、身份和布局统一放入声明式模型。

如果你从前端转过来，可以直接带走 `UI = f(state)`、稳定 Key 和缩小依赖范围这些经验。需要放下的是“View 等于节点”和“VStack 等于 Flexbox”的直译习惯。SwiftUI 的 View Value、Identity/Lifetime、Proposal/Response 得重新学一遍，这部分省不了。

## 检查题

1. Auto Layout 与 CSS Flexbox 分别解决什么问题？
2. Result Builder 在 SwiftUI 中负责什么，又不负责什么？
3. 为什么 View Struct 被重新创建，`@State` 仍可能保留？
4. 使用数组 index 作为 Identity，删除首项后为什么会状态错位？
5. `VStack` 与纵向 Flexbox 有哪些相似和差异？
6. Modifier 顺序为什么会改变背景覆盖范围？
7. SwiftUI 与 UIKit 混合时，最重要的状态约束是什么？

## 延伸资料

- [Apple：Demystify SwiftUI](https://developer.apple.com/videos/play/wwdc2021/10022/)
- [Apple：Layout](https://developer.apple.com/documentation/swiftui/layout)
- [Apple：Custom layout](https://developer.apple.com/documentation/swiftui/custom-layout)
- [Apple：Observation](https://developer.apple.com/documentation/observation)
- [Apple：Managing model data](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [Apple：Write a DSL using result builders](https://developer.apple.com/videos/play/wwdc2021/10253/)
