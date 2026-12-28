import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns picked photos into a compressed JPEG and a list thumbnail.
enum PhotoStorage {
    /// Longest side kept for the photo stored on an item.
    static let fullMaxPixel: CGFloat = 2048
    /// Longest side kept for grid and list thumbnails.
    static let thumbnailMaxPixel: CGFloat = 320
    static let jpegQuality: CGFloat = 0.72

    static func isJPEG(_ data: Data) -> Bool {
        data.count >= 3 && data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF
    }

    /// Bytes for PUT /api/photos. Already-JPEG data is sent as stored.
    static func jpegForUpload(_ data: Data) -> Data {
        if isJPEG(data) { return data }
        return (try? compressedJPEG(from: data)) ?? data
    }

    static func compressedJPEG(from imageData: Data) throws -> Data {
        try jpegData(from: imageData, maxPixel: fullMaxPixel, quality: jpegQuality)
    }

    static func thumbnailJPEG(from imageData: Data) throws -> Data {
        try jpegData(from: imageData, maxPixel: thumbnailMaxPixel, quality: 0.7)
    }

    private static func jpegData(from imageData: Data, maxPixel: CGFloat, quality: CGFloat) throws -> Data {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            throw CollectorError.invalidImage
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw CollectorError.invalidImage
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw CollectorError.invalidImage
        }
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
        ]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw CollectorError.invalidImage
        }
        return output as Data
    }
}
