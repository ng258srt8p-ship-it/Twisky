import Foundation

/// Extracted resource information from a PE file.
public struct ResourceInfo {
    public let resourceType: String
    public let resourceId: String
    public let language: UInt16
    public let codePage: UInt16
    public let characterSet: UInt16

    public init(
        resourceType: String,
        resourceId: String,
        language: UInt16 = 0,
        codePage: UInt16 = 0,
        characterSet: UInt16 = 0
    ) {
        self.resourceType = resourceType
        self.resourceId = resourceId
        self.language = language
        self.codePage = codePage
        self.characterSet = characterSet
    }
}
