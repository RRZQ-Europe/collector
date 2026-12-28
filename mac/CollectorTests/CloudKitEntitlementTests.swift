import XCTest
@testable import Collector

final class CloudKitEntitlementTests: XCTestCase {
    func testContainerIsCreatedOnlyWhenTheAppIsEntitled() {
        if CloudKitSync.isCloudKitEntitled {
            XCTAssertNotNil(CloudKitSync.makeContainer())
        } else {
            XCTAssertNil(CloudKitSync.makeContainer())
        }
    }
}
