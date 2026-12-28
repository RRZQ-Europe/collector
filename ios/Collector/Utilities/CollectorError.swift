import Foundation

enum CollectorError: Error, Equatable {
    case emptyName
    case invalidImage
    case builtInFieldProtected
    case nameFieldRequired
    case customFieldTypeNotAllowed
    case dropdownOptionsRequired
}
