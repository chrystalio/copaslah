import AppKit
import CryptoKit
import Foundation
import ImageIO

nonisolated struct ClipboardImage: Equatable, Sendable {
    let pngData: Data
    let thumbnailData: Data
    let width: Int
    let height: Int
    let digest: Data
}

nonisolated enum ClipboardCopyPayload: Equatable, Sendable {
    case text(String)
    case image(Data)
}

nonisolated enum ClipboardImageProcessor {
    static let maxBytes = 10_000_000
    static let maxPixelCount = 25_000_000
    static let thumbnailMaxDimension = 96

    static func process(_ data: Data?) -> ClipboardImage? {
        guard let data, !data.isEmpty, data.count <= maxBytes else { return nil }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let pixelWidth = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let pixelHeight = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              pixelWidth > 0, pixelHeight > 0,
              pixelWidth <= maxPixelCount / pixelHeight
        else { return nil }
        guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width > 0, image.height > 0
        else { return nil }

        guard let pngData = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]),
              pngData.count <= maxBytes
        else { return nil }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbnailMaxDimension,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary),
              let thumbnailData = NSBitmapImageRep(cgImage: thumbnail).representation(using: .png, properties: [:])
        else { return nil }

        return ClipboardImage(
            pngData: pngData,
            thumbnailData: thumbnailData,
            width: image.width,
            height: image.height,
            digest: Data(SHA256.hash(data: pngData))
        )
    }
}
