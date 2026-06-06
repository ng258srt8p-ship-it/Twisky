import Foundation

/// Resource directory from a PE file.
public struct ResourceDirectory {
    public let characteristics: UInt32
    public let timeDateStamp: UInt32
    public let majorVersion: UInt16
    public let minorVersion: UInt16
    public let entries: [ResourceEntry]

    /// Get entries by name.
    public func entriesByName() -> [ResourceEntry] {
        return entries.filter { $0.name != nil }
    }

    /// Get entries by ID.
    public func entriesById() -> [ResourceEntry] {
        return entries.filter { $0.name == nil }
    }

    /// Get a specific resource entry by name.
    public func entry(named name: String) -> ResourceEntry? {
        return entries.first { $0.name == name }
    }

    /// Get a specific resource entry by ID.
    public func entry(withId id: UInt32) -> ResourceEntry? {
        return entries.first { $0.name == nil && $0.id == id }
    }
}

/// A single resource entry within a resource directory.
public struct ResourceEntry {
    public let name: String?
    public let id: UInt32
    public let characteristics: UInt32
    public let childDirectory: ResourceDirectory?

    /// Whether this entry points to a sub-directory.
    public var isDirectory: Bool {
        return childDirectory != nil
    }

    /// Human-readable name for display.
    public var displayName: String {
        if let name = name {
            return name
        }
        // ID-based entry
        switch id {
        case 1: return "CURSOR"
        case 2: return "BITMAP"
        case 3: return "ICON"
        case 4: return "MENU"
        case 5: return "DIALOG"
        case 6: return "STRING"
        case 7: return "FONTDIR"
        case 8: return "FONT"
        case 9: return "ACCELERATORS"
        case 10: return "RCDATA"
        case 11: return "MESSAGETABLE"
        case 12: return "GROUP_CURSOR"
        case 14: return "GROUP_ICON"
        case 16: return "VERSION"
        case 17: return "DLGINCLUDE"
        case 19: return "PLUGPLAY"
        case 20: return "VXD"
        case 21: return "ANICURSOR"
        case 22: return "ANIICON"
        case 23: return "HTML"
        case 24: return "MANIFEST"
        default: return "ID_\(id)"
        }
    }
}
