import AppKit
import SwiftData
import XCTest
@testable import CopasLahCore

@MainActor
final class ClipboardStoreTests: XCTestCase {
    private let suiteName = "id.my.krisdev.CopasLah.tests.store"
    private var containers: [ModelContainer] = []

    private func makeStore(imageByteBudget: Int = ClipboardStore.maxTotalImageBytes) -> ClipboardStore {
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let container = try! ModelContainer(
            for: ClipboardItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        containers.append(container)
        return ClipboardStore(
            context: container.mainContext,
            defaults: defaults,
            imageByteBudget: imageByteBudget
        )
    }

    private func makeImage(width: Int, height: Int, red: CGFloat = 1, green: CGFloat = 0.42, blue: CGFloat = 0.29) -> ClipboardImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let data = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
        return ClipboardImageProcessor.process(data)!
    }

    func testTextCaptureDedupMovesToTopAndRespectsLimit() {
        let store = makeStore()
        store.historyLimit = 2

        store.capture("first")
        store.capture("second")
        store.capture("first")

        XCTAssertEqual(store.items.map(\.text), ["first", "second"])

        store.capture("third")
        XCTAssertEqual(store.items.map(\.text), ["third", "first"])
    }

    func testTextCaptureSkipsEmptyAndOversizedEntries() {
        let store = makeStore()
        store.capture("   \n ")
        store.capture(nil)
        store.capture(String(repeating: "a", count: ClipboardStore.maxItemBytes + 1))
        XCTAssertTrue(store.items.isEmpty)
    }

    func testImageCaptureSetsFieldsAndDedupsByDigest() {
        let store = makeStore()
        let firstImage = makeImage(width: 40, height: 20)
        let secondImage = makeImage(width: 30, height: 30, red: 0.2, green: 0.6, blue: 0.9)

        store.capture(firstImage)
        store.capture(secondImage)
        store.capture(firstImage)

        XCTAssertEqual(store.items.count, 2)
        let top = store.items[0]
        XCTAssertTrue(top.isImage)
        XCTAssertEqual(top.text, "")
        XCTAssertEqual(top.imageWidth, 40)
        XCTAssertEqual(top.imageHeight, 20)
        XCTAssertEqual(top.imageDigest, firstImage.digest)
        XCTAssertEqual(top.imageByteCount, firstImage.pngData.count)
        XCTAssertEqual(top.imageData, firstImage.pngData)
        XCTAssertEqual(store.items[1].imageDigest, secondImage.digest)
    }

    func testImageCaptureRejectsOversizedPayload() {
        let store = makeStore()
        let oversized = ClipboardImage(
            pngData: Data(count: ClipboardImageProcessor.maxBytes + 1),
            thumbnailData: Data(),
            width: 1,
            height: 1,
            digest: Data([1])
        )
        store.capture(oversized)
        XCTAssertTrue(store.items.isEmpty)
    }

    func testImageBudgetEvictsOldestImagesOnly() {
        let images = (0..<3).map { index in
            makeImage(width: 20 + index, height: 20, green: CGFloat(index) / 3)
        }
        let budget = images[1].pngData.count + images[2].pngData.count + 1
        let store = makeStore(imageByteBudget: budget)

        store.capture(images[0], createdAt: Date(timeIntervalSince1970: 1))
        store.capture(images[1], createdAt: Date(timeIntervalSince1970: 2))
        store.capture(images[2], createdAt: Date(timeIntervalSince1970: 3))

        XCTAssertEqual(store.items.count, 2)
        XCTAssertEqual(store.items[0].imageDigest, images[2].digest)
        XCTAssertEqual(store.items[1].imageDigest, images[1].digest)
    }

    func testClearRemovesAllItems() {
        let store = makeStore()
        store.capture("text")
        store.capture(makeImage(width: 10, height: 10))
        XCTAssertEqual(store.items.count, 2)

        store.clear()
        XCTAssertTrue(store.items.isEmpty)
    }
}
