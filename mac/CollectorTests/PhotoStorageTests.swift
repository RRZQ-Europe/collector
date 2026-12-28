import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import Collector

@MainActor
final class PhotoStorageTests: XCTestCase {
    func testCompressionAndThumbnailRespectPixelLimits() throws {
        let source = try TestImages.solidPNG(width: 3000, height: 1500)
        let full = try PhotoStorage.compressedJPEG(from: source)
        let thumbnail = try PhotoStorage.thumbnailJPEG(from: full)

        XCTAssertEqual(Array(full.prefix(2)), [0xFF, 0xD8])
        XCTAssertEqual(Array(thumbnail.prefix(2)), [0xFF, 0xD8])

        let fullSize = try TestImages.pixelSize(of: full)
        let thumbSize = try TestImages.pixelSize(of: thumbnail)
        XCTAssertLessThanOrEqual(max(fullSize.width, fullSize.height), Int(PhotoStorage.fullMaxPixel))
        XCTAssertEqual(max(fullSize.width, fullSize.height), 2048)
        XCTAssertLessThanOrEqual(max(thumbSize.width, thumbSize.height), Int(PhotoStorage.thumbnailMaxPixel))
        XCTAssertEqual(max(thumbSize.width, thumbSize.height), 320)
        XCTAssertLessThan(thumbSize.width * thumbSize.height, fullSize.width * fullSize.height)
    }

    func testAddedPhotoStoresJPEGAndThumbnail() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let repository = CollectorRepository(context: container.mainContext)
        let collection = try repository.createCollection(name: "Stamps")
        let item = try repository.createItem(in: collection)
        let photo = try repository.addPhoto(to: item, imageData: TestImages.solidPNG(width: 800, height: 600))

        XCTAssertEqual(photo.sortOrder, 0)
        XCTAssertEqual(photo.itemId, item.id)
        XCTAssertEqual(Array(photo.imageData.prefix(2)), [0xFF, 0xD8])
        XCTAssertEqual(Array(photo.thumbnailData.prefix(2)), [0xFF, 0xD8])
        XCTAssertLessThan(photo.thumbnailData.count, photo.imageData.count)
        XCTAssertEqual(item.mainPhoto?.id, photo.id)

        let second = try repository.addPhoto(to: item, imageData: TestImages.solidPNG(width: 400, height: 400))
        XCTAssertEqual(second.sortOrder, 1)
        XCTAssertEqual(try repository.fetchPhotos(for: item.id).map(\.id), [photo.id, second.id])
    }

    func testInvalidImageIsRejected() {
        XCTAssertThrowsError(try PhotoStorage.compressedJPEG(from: Data("not an image".utf8))) { error in
            XCTAssertEqual(error as? CollectorError, .invalidImage)
        }
    }
}

enum TestImages {
    static func solidPNG(width: Int, height: Int) throws -> Data {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw CollectorError.invalidImage
        }
        context.setFillColor(CGColor(red: 0.1, green: 0.4, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        guard let painted = context.makeImage() else { throw CollectorError.invalidImage }

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            throw CollectorError.invalidImage
        }
        CGImageDestinationAddImage(destination, painted, nil)
        guard CGImageDestinationFinalize(destination) else { throw CollectorError.invalidImage }
        return data as Data
    }

    static func pixelSize(of data: Data) throws -> (width: Int, height: Int) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
              let height = properties[kCGImagePropertyPixelHeight] as? NSNumber
        else {
            throw CollectorError.invalidImage
        }
        return (width.intValue, height.intValue)
    }
}
