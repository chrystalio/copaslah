import AppKit
import CryptoKit
import ImageIO
import XCTest
@testable import CopasLahCore

final class ClipboardImageProcessorTests: XCTestCase {
    private let pngSignature: [UInt8] = [0x89, 0x50, 0x4E, 0x47]

    private func makeImage(width: Int, height: Int) -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: 1, green: 0.42, blue: 0.29, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    private func pngData(_ image: CGImage) -> Data {
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    }

    private func tiffData(_ image: CGImage) -> Data {
        NSBitmapImageRep(cgImage: image).representation(using: .tiff, properties: [:])!
    }

    private func decodeSize(_ data: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        return (image.width, image.height)
    }

    func testConstants() {
        XCTAssertEqual(ClipboardImageProcessor.maxBytes, 10_000_000)
        XCTAssertEqual(ClipboardImageProcessor.maxPixelCount, 25_000_000)
        XCTAssertEqual(ClipboardImageProcessor.thumbnailMaxDimension, 96)
    }

    func testProcessesPNGWithDimensionsThumbnailAndDigest() throws {
        let processed = try XCTUnwrap(ClipboardImageProcessor.process(pngData(makeImage(width: 200, height: 100))))
        XCTAssertEqual(processed.width, 200)
        XCTAssertEqual(processed.height, 100)
        XCTAssertTrue(processed.pngData.starts(with: pngSignature))
        XCTAssertEqual(decodeSize(processed.pngData)?.width, 200)
        XCTAssertEqual(processed.digest, Data(SHA256.hash(data: processed.pngData)))

        let thumb = try XCTUnwrap(decodeSize(processed.thumbnailData))
        XCTAssertEqual(thumb.width, 96)
        XCTAssertEqual(thumb.height, 48)
        XCTAssertTrue(processed.thumbnailData.starts(with: pngSignature))
    }

    func testPortraitThumbnailPreservesAspect() throws {
        let processed = try XCTUnwrap(ClipboardImageProcessor.process(pngData(makeImage(width: 100, height: 200))))
        XCTAssertEqual(processed.width, 100)
        XCTAssertEqual(processed.height, 200)
        let thumb = try XCTUnwrap(decodeSize(processed.thumbnailData))
        XCTAssertEqual(thumb.width, 48)
        XCTAssertEqual(thumb.height, 96)
    }

    func testConvertsTIFFToPNG() throws {
        let processed = try XCTUnwrap(ClipboardImageProcessor.process(tiffData(makeImage(width: 64, height: 64))))
        XCTAssertEqual(processed.width, 64)
        XCTAssertEqual(processed.height, 64)
        XCTAssertTrue(processed.pngData.starts(with: pngSignature))
    }

    func testDigestIsStableForIdenticalImagesAndDistinctForDifferentImages() throws {
        let first = try XCTUnwrap(ClipboardImageProcessor.process(pngData(makeImage(width: 200, height: 100))))
        let repeated = try XCTUnwrap(ClipboardImageProcessor.process(pngData(makeImage(width: 200, height: 100))))
        let other = try XCTUnwrap(ClipboardImageProcessor.process(pngData(makeImage(width: 20, height: 10))))
        XCTAssertEqual(first.digest, repeated.digest)
        XCTAssertNotEqual(first.digest, other.digest)
    }

    func testRejectsInvalidInput() {
        XCTAssertNil(ClipboardImageProcessor.process(nil))
        XCTAssertNil(ClipboardImageProcessor.process(Data()))
        XCTAssertNil(ClipboardImageProcessor.process(Data("not an image".utf8)))
        XCTAssertNil(ClipboardImageProcessor.process(Data(count: ClipboardImageProcessor.maxBytes + 1)))
    }

    func testRejectsImageAbovePixelBudget() {
        let huge = makeImage(width: 6000, height: 5000)
        XCTAssertNil(ClipboardImageProcessor.process(pngData(huge)))
    }
}
