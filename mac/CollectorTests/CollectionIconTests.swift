import SwiftData
import XCTest
@testable import Collector

@MainActor
final class CollectionIconTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: CollectorRepository!

    override func setUp() async throws {
        container = try Persistence.makeContainer(inMemory: true)
        repository = CollectorRepository(context: container.mainContext)
    }

    override func tearDown() async throws {
        repository = nil
        container = nil
    }

    func testPreviewUsesUploadedIconThenFirstItemPhoto() throws {
        let collection = try repository.createCollection(name: "Cards")
        XCTAssertNil(collection.previewImageData)

        let first = try repository.createItem(in: collection)
        let second = try repository.createItem(in: collection)
        first.createdAt = Date(timeIntervalSince1970: 10)
        second.createdAt = Date(timeIntervalSince1970: 20)
        try container.mainContext.save()

        _ = try repository.addPhoto(to: second, imageData: TestImages.solidPNG(width: 240, height: 180))
        XCTAssertNil(collection.previewImageData, "Only the earliest item supplies the preview photo.")

        let firstPhoto = try repository.addPhoto(to: first, imageData: TestImages.solidPNG(width: 320, height: 200))
        XCTAssertEqual(collection.previewImageData, firstPhoto.thumbnailData)

        try repository.updateIcon(
            for: collection,
            imageData: TestImages.solidPNG(width: 180, height: 180)
        )
        XCTAssertEqual(collection.previewImageData, collection.iconImageData)
        XCTAssertNotEqual(collection.previewImageData, firstPhoto.thumbnailData)

        try repository.updateIcon(for: collection, imageData: nil)
        XCTAssertEqual(collection.previewImageData, firstPhoto.thumbnailData)

        try repository.softDelete(firstPhoto)
        XCTAssertNil(collection.previewImageData)
    }
}
