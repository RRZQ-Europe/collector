import Foundation
import SwiftData

/// Opens the on-device SwiftData store. Nothing here requires a network.
enum Persistence {
    static let schema = Schema([
        Collection.self,
        FieldDefinition.self,
        Item.self,
        ItemValue.self,
        ItemPhoto.self,
    ])

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            "Collector",
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
