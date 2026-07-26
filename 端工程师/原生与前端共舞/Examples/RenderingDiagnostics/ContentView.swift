import SwiftUI

struct ContentView: View {
    @StateObject private var controller = JankController()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("问题场景", selection: $controller.selectedScenario) {
                    ForEach(JankScenario.allCases) { scenario in
                        Text(scenario.rawValue).tag(scenario)
                    }
                }
                .pickerStyle(.segmented)

                Text(controller.selectedScenario.observation)
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack {
                    Button("运行问题版", role: .destructive) {
                        Task {
                            await controller.runProblem()
                        }
                    }
                    Button("运行修复版") {
                        Task {
                            await controller.runFixed()
                        }
                    }
                }
                .buttonStyle(.borderedProminent)

                VStack(alignment: .leading, spacing: 4) {
                    Text(controller.status)
                    if let duration = controller.measuredDuration {
                        Text(duration, format: .number.precision(.fractionLength(3)))
                            + Text(" 秒（仅作本次观测）")
                    }
                }
                .font(.footnote.monospaced())
                .frame(maxWidth: .infinity, alignment: .leading)

                scenarioContent
            }
            .padding()
            .navigationTitle("Rendering Diagnostics")
            .safeAreaInset(edge: .bottom) {
                Text(
                    "请用 Instruments 的 Time Profiler、Core Animation 和 Hangs 模板观察。" +
                    "Simulator 结果不能替代真机 Release 构建。"
                )
                .font(.caption)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.regularMaterial)
            }
        }
    }

    @ViewBuilder
    private var scenarioContent: some View {
        switch controller.selectedScenario {
        case .mainThreadWork:
            Spacer()
            ProgressView()
                .controlSize(.large)
            Text("问题版运行时，主线程阻塞会使动画暂停。")
            Spacer()
        case .imageDecode:
            if let image = controller.decodedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 280)
            } else {
                ContentUnavailableView(
                    "尚未生成图片",
                    systemImage: "photo"
                )
            }
        case .excessiveLayout:
            ScrollView {
                if controller.usesLazyLayout {
                    LazyVStack {
                        rows
                    }
                } else {
                    VStack {
                        rows
                    }
                }
            }
        }
    }

    private var rows: some View {
        ForEach(0..<controller.layoutItemCount, id: \.self) { index in
            HStack {
                Image(systemName: "square.stack.3d.up")
                Text("Rendering row \(index)")
                Spacer()
            }
            .padding(.vertical, 8)
        }
    }
}

#Preview {
    ContentView()
}

