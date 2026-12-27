import AppKit
import ImageIO
import CryptoKit

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if condition { print("PASS: \(message)") } else { print("FAIL: \(message)"); failures += 1 }
}

func makeImage(width: Int, height: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.setFillColor(CGColor(red: 1, green: 0.42, blue: 0.29, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()!
}

func pngData(_ image: CGImage) -> Data {
    NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
}

func tiffData(_ image: CGImage) -> Data {
    NSBitmapImageRep(cgImage: image).representation(using: .tiff, properties: [:])!
}

func decodeSize(_ data: Data) -> (width: Int, height: Int)? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    return (image.width, image.height)
}

let pngSignature: [UInt8] = [0x89, 0x50, 0x4E, 0x47]

check(ClipboardImageProcessor.maxBytes == 10_000_000, "cap is 10 MB")
check(ClipboardImageProcessor.thumbnailMaxDimension == 96, "thumbnail max dimension is 96")

let landscape = ClipboardImageProcessor.process(pngData(makeImage(width: 200, height: 100)))
check(landscape != nil, "PNG input decodes")
check(landscape?.width == 200 && landscape?.height == 100, "dimensions preserved")
check(landscape?.pngData.starts(with: pngSignature) == true, "stored bytes are PNG")
check(landscape.flatMap { decodeSize($0.pngData) }?.width == 200, "stored PNG decodes")

if let thumbData = landscape?.thumbnailData, let thumb = decodeSize(thumbData) {
    check(thumb.width == 96 && thumb.height == 48, "landscape thumbnail is 96x48")
    check(thumbData.starts(with: pngSignature), "thumbnail is PNG")
} else {
    check(false, "thumbnail decodes")
}

let portrait = ClipboardImageProcessor.process(pngData(makeImage(width: 100, height: 200)))
check(portrait?.width == 100 && portrait?.height == 200, "portrait dimensions preserved")
if let thumbData = portrait?.thumbnailData, let thumb = decodeSize(thumbData) {
    check(thumb.width == 48 && thumb.height == 96, "portrait thumbnail is 48x96")
} else {
    check(false, "portrait thumbnail decodes")
}

let tiff = ClipboardImageProcessor.process(tiffData(makeImage(width: 64, height: 64)))
check(tiff?.width == 64 && tiff?.height == 64, "TIFF input converts")
check(tiff?.pngData.starts(with: pngSignature) == true, "TIFF stored as PNG")

check(ClipboardImageProcessor.process(nil) == nil, "nil data rejected")
check(ClipboardImageProcessor.process(Data()) == nil, "empty data rejected")
check(ClipboardImageProcessor.process(Data("not an image".utf8)) == nil, "garbage rejected")
check(ClipboardImageProcessor.process(Data(count: ClipboardImageProcessor.maxBytes + 1)) == nil, "data over cap rejected before decode")


check(ClipboardImageProcessor.maxPixelCount == 25_000_000, "pixel cap is 25 MP")

let repeated = ClipboardImageProcessor.process(pngData(makeImage(width: 200, height: 100)))
check(landscape?.digest == repeated?.digest, "digest is stable for identical images")
let other = ClipboardImageProcessor.process(pngData(makeImage(width: 20, height: 10)))
check(other?.digest != landscape?.digest, "digest differs for different images")
if let png = landscape?.pngData {
    let expectedDigest = Data(SHA256.hash(data: png))
    check(landscape?.digest == expectedDigest, "digest is SHA-256 of stored PNG")
}
let huge = makeImage(width: 6000, height: 5000)
check(ClipboardImageProcessor.process(pngData(huge)) == nil, "image above pixel budget rejected")

if failures > 0 { exit(1) }
print("ALL PASS")
