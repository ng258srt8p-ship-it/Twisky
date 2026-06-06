import Foundation
import AppKit

public struct PEError: Error {
    public let message: String

    static let invalidPEFile = PEError(message: "Invalid PE file")
}

public enum Architecture: Hashable, Sendable {
    case x32
    case x64
    case unknown

    public func toString() -> String? {
        switch self {
        case .x32: "32-bit"
        case .x64: "64-bit"
        default: nil
        }
    }
}

public struct PEFile: Hashable, Equatable, Sendable {
    public let url: URL
    public let coffFileHeader: COFFFileHeader
    public let optionalHeader: OptionalHeader?
    public let sections: [Section]
    private let fileSize: UInt64

    public init?(url: URL?) throws {
        guard let url else { return nil }
        try self.init(url: url)
    }

    public init(url: URL) throws {
        self.url = url
        let fileHandle = try FileHandle(forReadingFrom: url)
        defer { try? fileHandle.close() }

        self.fileSize = try fileHandle.seekToEnd()

        let peOffset = fileHandle.extract(UInt32.self, offset: 0x3C) ?? 0
        var offset = UInt64(peOffset)

        guard offset + 4 <= fileSize, let peHeader = fileHandle.extract(UInt32.self, offset: offset), peHeader.bigEndian == 0x50450000 else {
            throw PEError.invalidPEFile
        }
        offset += 4

        guard offset <= fileSize else {
            throw PEError.invalidPEFile
        }

        let coffFileHeader = COFFFileHeader(handle: fileHandle, offset: offset, fileSize: fileSize)
        offset += 24
        self.coffFileHeader = coffFileHeader

        if coffFileHeader.sizeOfOptionalHeader > 0 {
            guard offset + UInt64(coffFileHeader.sizeOfOptionalHeader) <= fileSize else {
                throw PEError.invalidPEFile
            }
            guard let optionalHeader = OptionalHeader(handle: fileHandle, offset: offset, fileSize: fileSize) else {
                throw PEError.invalidPEFile
            }
            self.optionalHeader = optionalHeader
            offset += UInt64(coffFileHeader.sizeOfOptionalHeader)
        } else {
            self.optionalHeader = nil
        }

        var sections: [Section] = []
        for _ in 0..<coffFileHeader.numberOfSections {
            guard offset + 40 <= fileSize else {
                throw PEError.invalidPEFile
            }
            if let section = Section(handle: fileHandle, offset: offset, fileSize: fileSize) {
                sections.append(section)
            }
            offset += 40
        }
        self.sections = sections
    }

    public var architecture: Architecture {
        switch optionalHeader?.magic {
        case .pe32: .x32
        case .pe32Plus: .x64
        default: .unknown
        }
    }

    private func rsrc(handle: FileHandle, types: [ResourceType] = ResourceType.allCases) -> ResourceDirectoryTable? {
        if let resourceSection = sections.first(where: { $0.name == ".rsrc" }) {
            return ResourceDirectoryTable(
                handle: handle,
                pointerToRawData: UInt64(resourceSection.pointerToRawData),
                types: types,
                fileSize: fileSize
            )
        }
        return nil
    }

    public var rsrc: ResourceDirectoryTable? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        return rsrc(handle: handle)
    }

    public func bestIcon() -> NSImage? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let rsrc = rsrc(handle: handle, types: [.icon]) else { return nil }
        let icons = rsrc.allEntries
            .compactMap { entry -> NSImage? in
                guard let offset = entry.resolveRVA(sections: sections) else { return nil }
                let offset64 = UInt64(offset)
                let endOffset = offset64 + UInt64(entry.size)

                guard endOffset <= fileSize else { return nil }

                let bitmapInfo = BitmapInfoHeader(handle: handle, offset: offset64)
                if bitmapInfo.size != 40 {
                    do {
                        try handle.seek(toOffset: offset64)
                        guard let iconData = try handle.read(upToCount: Int(entry.size)),
                              iconData.count == Int(entry.size) else {
                            return nil
                        }
                        if let rep = NSBitmapImageRep(data: iconData) {
                            let image = NSImage(size: rep.size)
                            image.addRepresentation(rep)
                            return image
                        }
                    } catch {
                        return nil
                    }
                } else if bitmapInfo.colorFormat != .unknown {
                    return bitmapInfo.renderBitmap(handle: handle, offset: offset64 + UInt64(bitmapInfo.size))
                }
                return nil
            }
            .filter { $0.isValid }

        if let bestIcon = icons.max(by: { $0.size.height < $1.size.height }) {
            return bestIcon
        }
        return NSImage(size: .zero)
    }
}
