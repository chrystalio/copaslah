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
    var imageByteCount: Int?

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
        self.imageByteCount = image.pngData.count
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
    nonisolated static let maxTotalImageBytes = 200_000_000
    static let defaultHistoryLimit = 100
    static let historyLimitKey = "historyLimit"

    private let context: ModelContext
    private let defaults: UserDefaults
    private let imageByteBudget: Int

    private(set) var items: [ClipboardItem] = []

    var historyLimit: Int {
        didSet {
            defaults.set(historyLimit, forKey: Self.historyLimitKey)
            enforceLimit()
        }
    }

    init(
        context: ModelContext,
        defaults: UserDefaults = .standard,
        imageByteBudget: Int = ClipboardStore.maxTotalImageBytes
    ) {
        self.context = context
        self.defaults = defaults
        self.imageByteBudget = imageByteBudget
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
        let keptItems = Array(items.prefix(historyLimit))
        var itemsToDelete = Array(items.dropFirst(historyLimit))

        var totalImageBytes = keptItems.reduce(0) { $0 + imageByteCount(for: $1) }
        if totalImageBytes > imageByteBudget {
            for item in keptItems.reversed() where item.isImage {
                guard totalImageBytes > imageByteBudget else { break }
                totalImageBytes -= imageByteCount(for: item)
                itemsToDelete.append(item)
            }
        }

        guard !itemsToDelete.isEmpty else { return }
        for item in itemsToDelete {
            context.delete(item)
        }
        save()
        reload()
    }

    private func imageByteCount(for item: ClipboardItem) -> Int {
        item.imageByteCount ?? item.imageData?.count ?? 0
    }

    private func save() {
        try? context.save()
    }
}
