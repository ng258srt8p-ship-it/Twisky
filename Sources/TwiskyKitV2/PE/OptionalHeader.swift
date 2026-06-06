import Foundation

/// PE Optional Header with bounds-checked parsing.
/// Supports both PE32 (224 bytes standard) and PE32+ (240 bytes standard).
public struct OptionalHeader {
    public let magic: PEFile.PEMagic
    public let majorLinkerVersion: UInt8
    public let minorLinkerVersion: UInt8
    public let sizeOfCode: UInt32
    public let sizeOfInitializedData: UInt32
    public let sizeOfUninitializedData: UInt32
    public let addressOfEntryPoint: UInt32
    public let baseOfCode: UInt32
    public let baseOfData: UInt32? // PE32 only
    public let imageBase: UInt64
    public let sectionAlignment: UInt32
    public let fileAlignment: UInt32
    public let majorOperatingSystemVersion: UInt16
    public let minorOperatingSystemVersion: UInt16
    public let majorImageVersion: UInt16
    public let minorImageVersion: UInt16
    public let majorSubsystemVersion: UInt16
    public let minorSubsystemVersion: UInt16
    public let win32VersionValue: UInt32
    public let sizeOfImage: UInt32
    public let sizeOfHeaders: UInt32
    public let checkSum: UInt32
    public let subsystem: UInt16
    public let dllCharacteristics: UInt16
    public let sizeOfStackReserve: UInt64
    public let sizeOfStackCommit: UInt64
    public let sizeOfHeapReserve: UInt64
    public let sizeOfHeapCommit: UInt64
    public let loaderFlags: UInt32
    public let numberOfRvaAndSizes: UInt32
    public let dataDirectory: [DataDirectory]

    /// Standard directories in the data directory.
    public enum DataDirectoryType: Int {
        case export = 0
        case importDir = 1
        case resource = 2
        case exception = 3
        case certificate = 4
        case baseReloc = 5
        case debug = 6
        case architecture = 7
        case globalPtr = 8
        case tls = 9
        case loadConfig = 10
        case boundImport = 11
        case importAddr = 12
        case delayImportDesc = 13
        case clrRuntimeHeader = 14
        case reserved = 15
    }

    public init(data: Data, offset: Int) throws {
        guard offset + 2 <= data.count else {
            throw TwiskyError.peOutOfBounds("Optional header magic extends beyond file bounds")
        }

        let magicValue = try data.getUint16(offset)
        guard magicValue == 0x10b || magicValue == 0x20b else {
            throw TwiskyError.peInvalidFormat("Invalid optional header magic: 0x\(String(magicValue, radix: 16))")
        }

        self.magic = magicValue == 0x10b ? .pe32 : .pe32plus

        // Parse standard fields
        guard offset + 28 <= data.count else {
            throw TwiskyError.peOutOfBounds("Optional header standard fields extend beyond file bounds")
        }

        self.majorLinkerVersion = data[offset + 2]
        self.minorLinkerVersion = data[offset + 3]
        self.sizeOfCode = try data.getUint32(offset + 4)
        self.sizeOfInitializedData = try data.getUint32(offset + 8)
        self.sizeOfUninitializedData = try data.getUint32(offset + 12)
        self.addressOfEntryPoint = try data.getUint32(offset + 16)
        self.baseOfCode = try data.getUint32(offset + 20)

        // baseOfData is PE32 only
        var baseOfData: UInt32? = nil
        var nextOffset = offset + 24
        if magic == .pe32 {
            guard nextOffset + 4 <= data.count else {
                throw TwiskyError.peOutOfBounds("PE32 baseOfData extends beyond file bounds")
            }
            baseOfData = try data.getUint32(nextOffset)
            nextOffset += 4
        }
        self.baseOfData = baseOfData

        // imageBase
        let imageBaseSize = magic == .pe32 ? 4 : 8
        guard nextOffset + imageBaseSize <= data.count else {
            throw TwiskyError.peOutOfBounds("Optional header imageBase extends beyond file bounds")
        }
        if imageBaseSize == 8 {
            self.imageBase = try data.getUint64(nextOffset)
        } else {
            self.imageBase = UInt64(try data.getUint32(nextOffset))
        }
        nextOffset += imageBaseSize

        // Remaining standard fields
        guard nextOffset + 36 <= data.count else {
            throw TwiskyError.peOutOfBounds("Optional header remaining standard fields extend beyond file bounds")
        }
        self.sectionAlignment = try data.getUint32(nextOffset)
        self.fileAlignment = try data.getUint32(nextOffset + 4)
        self.majorOperatingSystemVersion = try data.getUint16(nextOffset + 8)
        self.minorOperatingSystemVersion = try data.getUint16(nextOffset + 10)
        self.majorImageVersion = try data.getUint16(nextOffset + 12)
        self.minorImageVersion = try data.getUint16(nextOffset + 14)
        self.majorSubsystemVersion = try data.getUint16(nextOffset + 16)
        self.minorSubsystemVersion = try data.getUint16(nextOffset + 18)
        self.win32VersionValue = try data.getUint32(nextOffset + 20)
        self.sizeOfImage = try data.getUint32(nextOffset + 24)
        self.sizeOfHeaders = try data.getUint32(nextOffset + 28)
        self.checkSum = try data.getUint32(nextOffset + 32)
        self.subsystem = try data.getUint16(nextOffset + 36)
        self.dllCharacteristics = try data.getUint16(nextOffset + 38)

        // Windows-specific fields
        let winSpecSize = magic == .pe32 ? 28 : 32 // 4 bytes less for loader flags in PE32+
        guard nextOffset + 38 + winSpecSize <= data.count else {
            throw TwiskyError.peOutOfBounds("Optional header Windows-specific fields extend beyond file bounds")
        }
        let winOffset = nextOffset + 38
        self.sizeOfStackReserve = magic == .pe32 ? UInt64(try data.getUint32(winOffset)) : try data.getUint64(winOffset)
        self.sizeOfStackCommit = magic == .pe32 ? UInt64(try data.getUint32(winOffset + 4)) : try data.getUint64(winOffset + 4)
        self.sizeOfHeapReserve = magic == .pe32 ? UInt64(try data.getUint32(winOffset + 8)) : try data.getUint64(winOffset + 8)
        self.sizeOfHeapCommit = magic == .pe32 ? UInt64(try data.getUint32(winOffset + 12)) : try data.getUint64(winOffset + 12)
        self.loaderFlags = try data.getUint32(winOffset + 16)
        self.numberOfRvaAndSizes = try data.getUint32(winOffset + 20)

        // Data directory
        var dataDirectory: [DataDirectory] = []
        let dataDirOffset = winOffset + 24
        let dataDirEntrySize = 8
        let numDirs = min(Int(self.numberOfRvaAndSizes), Int(DataDirectoryType.reserved.rawValue + 1))

        for i in 0..<numDirs {
            let dirOffset = dataDirOffset + (i * dataDirEntrySize)
            guard dirOffset + dataDirEntrySize <= data.count else {
                throw TwiskyError.peOutOfBounds("Data directory entry \(i) extends beyond file bounds")
            }
            let rva = try data.getUint32(dirOffset)
            let size = try data.getUint32(dirOffset + 4)
            dataDirectory.append(DataDirectory(index: i, virtualAddress: rva, size: size))
        }
        self.dataDirectory = dataDirectory
    }

    /// Get a data directory by type.
    public func getDataDirectory(_ type: DataDirectoryType) -> DataDirectory? {
        guard type.rawValue < dataDirectory.count else { return nil }
        return dataDirectory[type.rawValue]
    }
}

/// A single entry in the data directory.
public struct DataDirectory {
    public let index: Int
    public let virtualAddress: UInt32?
    public let size: UInt32

    public var isValid: Bool {
        return virtualAddress != nil && virtualAddress! > 0 && size > 0
    }
}
