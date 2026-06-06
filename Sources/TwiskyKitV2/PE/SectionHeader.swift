import Foundation

/// PE Section Header (Section Table Entry).
/// 40 bytes each.
public struct SectionHeader {
    public let name: String
    public let virtualSize: UInt32
    public let virtualAddress: UInt32
    public let sizeOfRawData: UInt32
    public let pointerToRawData: UInt32
    public let pointerToRelocations: UInt32
    public let pointerToLinenumbers: UInt32
    public let numberOfRelocations: UInt16
    public let numberOfLinenumbers: UInt16
    public let characteristics: UInt32

    public init(data: Data, offset: Int) throws {
        guard offset + 40 <= data.count else {
            throw TwiskyError.peOutOfBounds("Section header at offset \(offset) extends beyond file bounds")
        }

        // Read name (8 bytes, may not be null-terminated)
        let nameBytes = try data.getSlice(offset, 8)
        var nameStr = String(decoding: nameBytes, as: UTF8.self)
        // Trim null bytes and trailing spaces
        nameStr = nameStr.trimmingCharacters(in: CharacterSet(charactersIn: "\0 \t"))
        self.name = nameStr

        self.virtualSize = try data.getUint32(offset + 8)
        self.virtualAddress = try data.getUint32(offset + 12)
        self.sizeOfRawData = try data.getUint32(offset + 16)
        self.pointerToRawData = try data.getUint32(offset + 20)
        self.pointerToRelocations = try data.getUint32(offset + 24)
        self.pointerToLinenumbers = try data.getUint32(offset + 28)
        self.numberOfRelocations = try data.getUint16(offset + 32)
        self.numberOfLinenumbers = try data.getUint16(offset + 34)
        self.characteristics = try data.getUint32(offset + 36)

        // Validate section header
        guard !name.isEmpty else {
            throw TwiskyError.peInvalidFormat("Section header has empty name at offset \(offset)")
        }
    }

    /// Check if this section is readable.
    public var isReadable: Bool {
        return characteristics & 0x00000040 != 0
    }

    /// Check if this section is writable.
    public var isWritable: Bool {
        return characteristics & 0x00000080 != 0
    }

    /// Check if this section is executable.
    public var isExecutable: Bool {
        return characteristics & 0x00000020 != 0
    }

    /// Human-readable section name for display.
    public var displayName: String {
        if name.hasPrefix(".") {
            return name
        }
        return ".\(name)"
    }
}
