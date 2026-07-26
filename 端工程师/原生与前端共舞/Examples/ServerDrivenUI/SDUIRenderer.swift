import SwiftUI

struct SDUIRenderer: View {
    let page: PageSchema
    let onAction: (Action) -> Void

    var body: some View {
        ScrollView {
            SDUIComponentView(node: page.root, onAction: onAction)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
        }
    }
}

private struct SDUIComponentView: View {
    let node: ComponentNode
    let onAction: (Action) -> Void

    @ViewBuilder
    var body: some View {
        switch node {
        case let .text(value, style):
            text(value, style: style)
        case let .image(assetName):
            Image(systemName: systemImageName(for: assetName))
                .resizable()
                .scaledToFit()
                .frame(height: 120)
                .foregroundStyle(.tint)
                .accessibilityLabel(assetName)
        case let .button(title, action):
            Button(title) {
                onAction(action)
            }
            .buttonStyle(.borderedProminent)
        case let .stack(axis, spacing, children):
            switch axis {
            case .vertical:
                VStack(alignment: .leading, spacing: spacing) {
                    childrenView(children)
                }
            case .horizontal:
                HStack(alignment: .center, spacing: spacing) {
                    childrenView(children)
                }
            }
        }
    }

    @ViewBuilder
    private func text(_ value: String, style: TextStyle) -> some View {
        switch style {
        case .body:
            Text(value)
                .font(.body)
        case .headline:
            Text(value)
                .font(.title2.bold())
        }
    }

    @ViewBuilder
    private func childrenView(_ children: [ComponentNode]) -> some View {
        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
            SDUIComponentView(node: child, onAction: onAction)
        }
    }

    private func systemImageName(for assetName: String) -> String {
        switch assetName {
        case "course-cover":
            "books.vertical.fill"
        case "bridge-icon":
            "point.3.connected.trianglepath.dotted"
        default:
            "questionmark.square.dashed"
        }
    }
}
