import Foundation

/// COFF File Header (FileHeader) from the PE specification.
/// 20 bytes total.
public struct COFFHeader {
    public let machine: UInt16
    public let numberOfSections: UInt16
    public let timeDateStamp: UInt32
    public let pointerToSymbolTable: UInt32
    public let numberOfSymbols: UInt32
    public let sizeOfOptionalHeader: UInt16
    public let characteristics: UInt16

    public init(data: Data, offset: Int) throws {
        guard offset + 20 <= data.count else {
            throw TwiskyError.peOutOfBounds("COFF header at offset \(offset) extends beyond file bounds")
        }

        self.machine = try data.getUint16(offset)
        self.numberOfSections = try data.getUint16(offset + 2)
        self.timeDateStamp = try data.getUint32(offset + 4)
        self.pointerToSymbolTable = try data.getUint32(offset + 8)
        self.numberOfSymbols = try data.getUint32(offset + 12)
        self.sizeOfOptionalHeader = try data.getUint16(offset + 14)
        self.characteristics = try data.getUint16(offset + 16)

        // Validate
        guard machine != 0 else {
            throw TwiskyError.peInvalidFormat("COFF header has invalid machine type (0)")
        }
        guard numberOfSections > 0 else {
            throw TwiskyError.peInvalidFormat("COFF header has 0 sections")
        }
    }

    /// Human-readable machine type name.
    public var machineName: String {
        switch machine {
        case 0x14c: return "i386"
        case 0x8664: return "AMD64"
        case 0x1c0: return "ARM"
        case 0xaa64: return "ARM64"
        default: return "Unknown (0x\(String(machine, radix: 16)))"
        }
    }

    /// Human-readable characteristics.
    public var characteristicsDescription: String {
        var parts: [String] = []
        if characteristics & 0x2000 != 0 { parts.append("Executable") }
        if characteristics & 0x0002 != 0 { parts.append("32-bit") }
        return parts.joined(separator: ", ")
    }
}
