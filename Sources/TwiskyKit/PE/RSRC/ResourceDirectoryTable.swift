import Foundation
import SemanticVersion

public struct ResourceDirectoryTable: Hashable, Equatable, Sendable {
    public let characteristics: UInt32
    public let timeDateStamp: Date
    public let version: SemanticVersion
    public let numberOfNameEntries: UInt16
    public let numberOfIdEntries: UInt16
    public let subtables: [ResourceDirectoryTable]
    public let entries: [ResourceDataEntry]

    init(handle: FileHandle, pointerToRawData: UInt64, types: [ResourceType]?, fileSize: UInt64) {
        self.init(handle: handle, pointerToRawData: pointerToRawData, offset: 0, types: types, fileSize: fileSize)
    }

    init(
        handle: FileHandle,
        pointerToRawData: UInt64,
        offset initialOffset: UInt64,
        types: [ResourceType]? = nil,
        fileSize: UInt64
    ) {
        var offset = pointerToRawData + initialOffset

        guard offset + 16 <= fileSize else {
            self.characteristics = 0
            self.timeDateStamp = Date(timeIntervalSince1970: 0)
            self.version = SemanticVersion(0, 0, 0)
            self.numberOfNameEntries = 0
            self.numberOfIdEntries = 0
            self.subtables = []
            self.entries = []
            return
        }

        self.characteristics = handle.extract(UInt32.self, offset: offset) ?? 0
        offset += 4
        let timeDateStamp = handle.extract(UInt32.self, offset: offset) ?? 0
        self.timeDateStamp = Date(timeIntervalSince1970: TimeInterval(timeDateStamp))
        offset += 4
        let majorVersion = handle.extract(UInt16.self, offset: offset) ?? 0
        offset += 2
        let minorVersion = handle.extract(UInt16.self, offset: offset) ?? 0
        offset += 2
        self.version = SemanticVersion(Int(majorVersion), Int(minorVersion), 0)
        let numberOfNameEntries = handle.extract(UInt16.self, offset: offset) ?? 0
        self.numberOfNameEntries = numberOfNameEntries
        offset += 2
        let numberOfIdEntries = handle.extract(UInt16.self, offset: offset) ?? 0
        self.numberOfIdEntries = numberOfIdEntries
        offset += 2

        var subtables: [ResourceDirectoryTable] = []
        var entries: [ResourceDataEntry] = []

        for _ in 0..<numberOfNameEntries {
            guard offset + 8 <= fileSize else { break }
            offset += 8
        }

        for _ in 0..<numberOfIdEntries {
            guard offset + 8 <= fileSize else { break }
            let directoryEntry = ResourceDirectoryEntry.ID(handle: handle, offset: offset)
            offset += 8

            if let types {
                guard types.contains(directoryEntry.type) else { continue }
            }

            if directoryEntry.isDirectory {
                let subtable = ResourceDirectoryTable(
                    handle: handle,
                    pointerToRawData: pointerToRawData,
                    offset: UInt64(directoryEntry.offset),
                    types: types,
                    fileSize: fileSize
                )
                subtables.append(subtable)
            } else {
                let dataOffset = pointerToRawData + UInt64(directoryEntry.offset)
                if dataOffset + 16 <= fileSize, let entry = ResourceDataEntry(
                    handle: handle,
                    offset: dataOffset,
                    fileSize: fileSize
                ) {
                    entries.append(entry)
                }
            }
        }

        self.subtables = subtables
        self.entries = entries
    }

    public var allEntries: [ResourceDataEntry] {
        var entries = self.entries
        for subtable in subtables {
            entries.append(contentsOf: subtable.allEntries)
        }
        return entries
    }
}
