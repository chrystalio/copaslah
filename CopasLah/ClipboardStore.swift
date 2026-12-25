import Foundation
import Observation

struct ClipboardItem: Identifiable, Equatable {
    let id: UUID
    let text: String
    let createdAt: Date

    init(text: String, createdAt: Date = .now) {
        self.id = UUID()
        self.text = text
        self.createdAt = createdAt
    }
}

@Observable
final class ClipboardStore {
    static let maxItems = 200
    static let maxItemBytes = 1_000_000

    private(set) var items: [ClipboardItem] = []

    func capture(_ text: String?) {
        guard let text else { return }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard text.utf8.count <= Self.maxItemBytes else { return }

        items.removeAll { $0.text == text }
        items.insert(ClipboardItem(text: text), at: 0)

        if items.count > Self.maxItems {
            items.removeLast(items.count - Self.maxItems)
        }
    }

    func clear() {
        items.removeAll()
    }
}
