import Foundation

/// A minimal PE (Portable Executable) file parser with comprehensive bounds checking.
/// Parses COFF header, optional header, sections, and resources.
public struct PEFile {
    public let data: Data
    public let coffHeader: COFFHeader
    public let optionalHeader: OptionalHeader?
    public let sections: [SectionHeader]
    public let resources: ResourceDirectory?

    /// Magic number indicating PE32 or PE32+.
    public enum PEMagic: UInt16 {
        case pe32 = 0x10b
        case pe32plus = 0x20b
    }

    /// Machine type from COFF header.
    public enum MachineType: UInt16 {
        case i386 = 0x14c
        case amd64 = 0x8664
        case arm = 0x1c0
        case arm64 = 0xaa64
    }

    /// Create a PEFile from a file URL.
    public static func fromFile(at url: URL) throws -> PEFile {
        let data = try Data(contentsOf: url)
        return try parse(from: data)
    }

    /// Parse a PE file from raw data.
    public static func parse(from data: Data) throws -> PEFile {
        guard data.count >= 64 else {
            throw TwiskyError.peInvalidFormat("File too small to be a valid PE file (minimum 64 bytes)")
        }

        // Check DOS signature "MZ"
        let dosSignature = try data.getUint16(0)
        guard dosSignature == 0x5A4D else {
            throw TwiskyError.peInvalidFormat("Invalid DOS signature: expected 0x5A4D (MZ), got 0x\(String(dosSignature, radix: 16))")
        }

        // Get PE header offset from DOS header at offset 0x3C
        let peOffset = try data.getUint32(0x3C)

        // Validate PE offset
        guard peOffset < UInt32(data.count) else {
            throw TwiskyError.peOutOfBounds("PE header offset \(peOffset) is beyond file size \(data.count)")
        }

        // Check PE signature "PE\0\0"
        guard peOffset + 4 <= UInt32(data.count) else {
            throw TwiskyError.peOutOfBounds("PE signature extends beyond file bounds")
        }
        let peSignature = try data.getUint32(Int(peOffset))
        guard peSignature == 0x00004550 else {
            throw TwiskyError.peInvalidFormat("Invalid PE signature: expected 0x00004550 (PE\\0\\0), got 0x\(String(peSignature, radix: 16))")
        }

        // Parse COFF header at peOffset + 4
        let coffOffset = Int(peOffset) + 4
        guard coffOffset + 20 <= data.count else {
            throw TwiskyError.peOutOfBounds("COFF header extends beyond file bounds")
        }

        let coffHeader = try COFFHeader(data: data, offset: coffOffset)

        // Parse optional header if present
        var optionalHeader: OptionalHeader? = nil
        let optionalOffset = coffOffset + 20
        if coffHeader.sizeOfOptionalHeader > 0 {
            guard optionalOffset + Int(coffHeader.sizeOfOptionalHeader) <= data.count else {
                throw TwiskyError.peOutOfBounds("Optional header extends beyond file bounds")
            }
            optionalHeader = try OptionalHeader(data: data, offset: optionalOffset)
        }

        // Parse section headers
        var sections: [SectionHeader] = []
        let sectionsOffset = optionalOffset + Int(coffHeader.sizeOfOptionalHeader)
        for i in 0..<Int(coffHeader.numberOfSections) {
            let sectionOffset = sectionsOffset + (i * 40)
            guard sectionOffset + 40 <= data.count else {
                throw TwiskyError.peOutOfBounds("Section header \(i) extends beyond file bounds")
            }
            let section = try SectionHeader(data: data, offset: sectionOffset)
            sections.append(section)
        }

        // Parse resources if present
        var resources: ResourceDirectory? = nil
        if let optHeader = optionalHeader,
           let resourceRVA = optHeader.dataDirectory[0].virtualAddress,
           resourceRVA > 0 {
            resources = try parseResourceDirectory(data: data, sections: sections, rva: resourceRVA)
        }

        return PEFile(data: data, coffHeader: coffHeader, optionalHeader: optionalHeader, sections: sections, resources: resources)
    }

    /// Parse resource directory from an RVA.
    private static func parseResourceDirectory(data: Data, sections: [SectionHeader], rva: UInt32) throws -> ResourceDirectory {
        let fileOffset = rvaToFileOffset(rva, sections: sections)
        guard let fo = fileOffset, fo + 16 <= UInt32(data.count) else {
            throw TwiskyError.peOutOfBounds("Resource directory at RVA 0x\(String(rva, radix: 16)) cannot be resolved to a valid file offset")
        }

        let characteristics = try data.getUint32(Int(fo))
        let timeDateStamp = try data.getUint32(Int(fo) + 4)
        let majorVersion = try data.getUint16(Int(fo) + 8)
        let minorVersion = try data.getUint16(Int(fo) + 10)
        let numberOfNamedEntries = try data.getUint16(Int(fo) + 12)
        let numberOfIdEntries = try data.getUint16(Int(fo) + 14)

        var entries: [ResourceEntry] = []
        let entrySize = 8
        let totalEntries = Int(numberOfNamedEntries + numberOfIdEntries)

        for i in 0..<totalEntries {
            let entryOffset = Int(fo) + 16 + (i * entrySize)
            guard entryOffset + entrySize <= data.count else {
                throw TwiskyError.peOutOfBounds("Resource entry \(i) extends beyond file bounds")
            }

            let nameOffset = try data.getUint32(entryOffset)
            let entryCharacteristics = try data.getUint32(entryOffset + 4)

            var name: String? = nil

            if nameOffset & 0x80000000 != 0 {
                // Named entry
                let nameStringOffset = rvaToFileOffset(nameOffset & 0x7FFFFFFF, sections: sections)
                if let nsOffset = nameStringOffset, nsOffset + 4 <= UInt32(data.count) {
                    let nameLength = try data.getUint32(Int(nsOffset))
                    if nsOffset + 4 + nameLength <= UInt32(data.count) {
                        name = try data.getString(Int(nsOffset) + 8)
                    }
                }
            }

            // Check if this entry points to a directory (vs a leaf)
            let offsetField = nameOffset & 0x7FFFFFFF
            if entryCharacteristics & 0x40 != 0 {
                // This is a directory
                let childDir = try parseResourceDirectory(data: data, sections: sections, rva: offsetField)
                entries.append(ResourceEntry(name: name, id: nameOffset, characteristics: entryCharacteristics, childDirectory: childDir))
            } else {
                // Leaf entry - data entry
                entries.append(ResourceEntry(name: name, id: nameOffset, characteristics: entryCharacteristics, childDirectory: nil))
            }
        }

        return ResourceDirectory(
            characteristics: characteristics,
            timeDateStamp: timeDateStamp,
            majorVersion: majorVersion,
            minorVersion: minorVersion,
            entries: entries
        )
    }

    /// Convert an RVA to a file offset using section headers.
    private static func rvaToFileOffset(_ rva: UInt32, sections: [SectionHeader]) -> UInt32? {
        for section in sections {
            if rva >= section.virtualAddress && rva < section.virtualAddress + max(section.virtualSize, section.sizeOfRawData) {
                let offset = rva - section.virtualAddress + section.pointerToRawData
                return offset
            }
        }
        return nil
    }

    /// Get the PE magic type.
    public var magic: PEMagic? {
        return optionalHeader?.magic
    }

    /// Get the machine type.
    public var machineType: MachineType? {
        return MachineType(rawValue: coffHeader.machine)
    }

    /// Check if this is a 64-bit PE file.
    public var isPE32Plus: Bool {
        return optionalHeader?.magic == .pe32plus
    }

    /// Check if this is a 32-bit PE file.
    public var isPE32: Bool {
        return optionalHeader?.magic == .pe32
    }
}
