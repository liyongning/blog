import Observation
import SwiftUI

struct Tag: Identifiable, Equatable {
    let id: UUID
    var title: String
}

@Observable
final class TagStore {
    var tags = [
        Tag(id: UUID(), title: "JavaScript"),
        Tag(id: UUID(), title: "Swift"),
        Tag(id: UUID(), title: "Layout"),
        Tag(id: UUID(), title: "Identity"),
        Tag(id: UUID(), title: "Observation")
    ]

    func addTag() {
        tags.append(
            Tag(id: UUID(), title: "Tag \(tags.count + 1)")
        )
    }

    func removeFirst() {
        guard !tags.isEmpty else { return }
        tags.removeFirst()
    }

    func shuffle() {
        tags.shuffle()
    }
}

struct IdentityDemo: View {
    let tags: [Tag]
    let usesStableIdentity: Bool

    var body: some View {
        FlowLayout {
            if usesStableIdentity {
                ForEach(tags) { tag in
                    StatefulTag(tag: tag)
                }
            } else {
                ForEach(Array(tags.enumerated()), id: \.offset) { _, tag in
                    StatefulTag(tag: tag)
                }
            }
        }
    }
}

private struct StatefulTag: View {
    let tag: Tag
    @State private var tapCount = 0

    var body: some View {
        Button {
            tapCount += 1
        } label: {
            Text("\(tag.title) · \(tapCount)")
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.blue.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

