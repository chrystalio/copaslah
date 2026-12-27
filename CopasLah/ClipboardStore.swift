import Foundation
import Observation
import SwiftData

@Model
final class ClipboardItem {
    var text: String
    var createdAt: Date
    @Attribute(.externalStorage) var imageData: Data?
    var thumbnailData: Data?
    var imageWidth: Int?
    var imageHeight: Int?
    var imageDigest: Data?

    init(text: String, createdAt: Date = .now) {
        self.text = text
        self.createdAt = createdAt
    }

    init(image: ClipboardImage, createdAt: Date = .now) {
        self.text = ""
        self.imageData = image.pngData
        self.thumbnailData = image.thumbnailData
        self.imageWidth = image.width
        self.imageHeight = image.height
        self.imageDigest = image.digest
        self.createdAt = createdAt
    }
}

extension ClipboardItem {
    var isImage: Bool { imageWidth != nil }
}

@MainActor
@Observable
final class ClipboardStore {
    static let maxItemBytes = 1_000_000
    static let defaultHistoryLimit = 100
    static let historyLimitKey = "historyLimit"

    private let context: ModelContext
    private let defaults: UserDefaults

    private(set) var items: [ClipboardItem] = []

    var historyLimit: Int {
        didSet {
            defaults.set(historyLimit, forKey: Self.historyLimitKey)
            enforceLimit()
        }
    }

    init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
        let storedLimit = defaults.integer(forKey: Self.historyLimitKey)
        self.historyLimit = storedLimit > 0 ? storedLimit : Self.defaultHistoryLimit
        reload()
        enforceLimit()
    }

    func capture(_ text: String?) {
        guard let text else { return }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard text.utf8.count <= Self.maxItemBytes else { return }

        for existing in items where existing.text == text {
            context.delete(existing)
        }

        context.insert(ClipboardItem(text: text))
        save()
        reload()
        enforceLimit()
    }

    func capture(_ image: ClipboardImage?, createdAt: Date = .now) {
        guard let image, image.pngData.count <= ClipboardImageProcessor.maxBytes else { return }

        for existing in items where existing.imageDigest == image.digest {
            context.delete(existing)
        }

        context.insert(ClipboardItem(image: image, createdAt: createdAt))
        save()
        reload()
        enforceLimit()
    }

    func clear() {
        for item in items {
            context.delete(item)
        }
        save()
        items.removeAll()
    }

    private func reload() {
        let descriptor = FetchDescriptor<ClipboardItem>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        items = (try? context.fetch(descriptor)) ?? []
    }

    private func enforceLimit() {
        guard items.count > historyLimit else { return }
        for item in items.dropFirst(historyLimit) {
            context.delete(item)
        }
        save()
        reload()
    }

    private func save() {
        try? context.save()
    }
}
