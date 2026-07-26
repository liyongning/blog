import SwiftUI

struct ContentView: View {
    @State private var store = TagStore()
    @State private var usesStableIdentity = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Toggle("使用稳定 UUID 作为 View Identity", isOn: $usesStableIdentity)

                    IdentityDemo(
                        tags: store.tags,
                        usesStableIdentity: usesStableIdentity
                    )
                    .animation(.default, value: store.tags)

                    HStack {
                        Button("添加") {
                            store.addTag()
                        }
                        Button("删除第一个", role: .destructive) {
                            store.removeFirst()
                        }
                        Button("打乱") {
                            store.shuffle()
                        }
                    }
                    .buttonStyle(.bordered)

                    GroupBox("观察方法") {
                        Text(
                            "先点击几个 Tag 增加局部计数，再关闭稳定 Identity 并执行“删除第一个”或“打乱”。" +
                            "索引身份会让 @State 跟着位置走，而不是跟着真正的 Tag 走。"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .navigationTitle("SwiftUI Identity")
        }
    }
}

#Preview {
    ContentView()
}

