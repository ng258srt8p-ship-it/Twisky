import XCTest
@testable import TwiskyKit

final class PEFileTests: XCTestCase {
    func writeMinimalPE() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-\(UUID().uuidString).exe")

        var data = Data()

        // DOS header: 64 bytes
        data.append(contentsOf: [0x4D, 0x5A]) // "MZ"
        data.append(Data(count: 58))
        // e_lfanew at offset 0x3C
        let peOffset: UInt32 = 64
        data.replaceSubrange(0x3C..<0x40, with: withUnsafeBytes(of: peOffset) { Data($0) })

        // PE signature "PE\0\0"
        data.append(contentsOf: [0x50, 0x45, 0x00, 0x00])

        // COFF header (20 bytes)
        let machine: UInt16 = 0x8664 // AMD64
        withUnsafeBytes(of: machine) { data.append(contentsOf: $0) }
        let numberOfSections: UInt16 = 1
        withUnsafeBytes(of: numberOfSections) { data.append(contentsOf: $0) }
        let timeStamp: UInt32 = 0
        withUnsafeBytes(of: timeStamp) { data.append(contentsOf: $0) }
        let ptrSymbols: UInt32 = 0
        withUnsafeBytes(of: ptrSymbols) { data.append(contentsOf: $0) }
        let numSymbols: UInt32 = 0
        withUnsafeBytes(of: numSymbols) { data.append(contentsOf: $0) }
        let sizeOptional: UInt16 = 240 // PE32+ optional header size
        withUnsafeBytes(of: sizeOptional) { data.append(contentsOf: $0) }
        let characteristics: UInt16 = 0x0022 // executable + large address aware
        withUnsafeBytes(of: characteristics) { data.append(contentsOf: $0) }

        // Standard COFF fields (PE32+)
        let magic: UInt16 = 0x020B // PE32+
        withUnsafeBytes(of: magic) { data.append(contentsOf: $0) }
        let linkerVersion: UInt8 = 14
        data.append(linkerVersion)
        data.append(0) // linker minor
        let codeSize: UInt32 = 512
        withUnsafeBytes(of: codeSize) { data.append(contentsOf: $0) }
        let initData: UInt32 = 0
        withUnsafeBytes(of: initData) { data.append(contentsOf: $0) }
        let uninitData: UInt32 = 0
        withUnsafeBytes(of: uninitData) { data.append(contentsOf: $0) }
        let entryPoint: UInt32 = 0x1000
        withUnsafeBytes(of: entryPoint) { data.append(contentsOf: $0) }
        let baseCode: UInt32 = 0x1000
        withUnsafeBytes(of: baseCode) { data.append(contentsOf: $0) }

        // Image base (8 bytes for PE32+)
        let imageBase: UInt64 = 0x140000000
        withUnsafeBytes(of: imageBase) { data.append(contentsOf: $0) }

        // Section alignment and file alignment
        let sectionAlign: UInt32 = 0x1000
        withUnsafeBytes(of: sectionAlign) { data.append(contentsOf: $0) }
        let fileAlign: UInt32 = 0x200
        withUnsafeBytes(of: fileAlign) { data.append(contentsOf: $0) }

        // OS, image, subsystem versions
        let osMajor: UInt16 = 6
        withUnsafeBytes(of: osMajor) { data.append(contentsOf: $0) }
        let osMinor: UInt16 = 0
        withUnsafeBytes(of: osMinor) { data.append(contentsOf: $0) }
        let imgMajor: UInt16 = 0
        withUnsafeBytes(of: imgMajor) { data.append(contentsOf: $0) }
        let imgMinor: UInt16 = 0
        withUnsafeBytes(of: imgMinor) { data.append(contentsOf: $0) }
        let subSysMajor: UInt16 = 6
        withUnsafeBytes(of: subSysMajor) { data.append(contentsOf: $0) }
        let subSysMinor: UInt16 = 0
        withUnsafeBytes(of: subSysMinor) { data.append(contentsOf: $0) }

        // Win32VersionValue
        let win32Version: UInt32 = 0
        withUnsafeBytes(of: win32Version) { data.append(contentsOf: $0) }

        // Image size, headers size, checksum
        let imgSize: UInt32 = 0x2000
        withUnsafeBytes(of: imgSize) { data.append(contentsOf: $0) }
        let headersSize: UInt32 = UInt32(data.count + 40) // + one section header
        withUnsafeBytes(of: headersSize) { data.append(contentsOf: $0) }
        let checksum: UInt32 = 0
        withUnsafeBytes(of: checksum) { data.append(contentsOf: $0) }

        // Subsystem
        let subsystem: UInt16 = 2 // GUI
        withUnsafeBytes(of: subsystem) { data.append(contentsOf: $0) }
        let dllFlags: UInt16 = 0
        withUnsafeBytes(of: dllFlags) { data.append(contentsOf: $0) }

        // Stack and heap reserves/commits (PE32+ uses 8-byte values)
        let stackReserve: UInt64 = 0x100000
        withUnsafeBytes(of: stackReserve) { data.append(contentsOf: $0) }
        let stackCommit: UInt64 = 0x1000
        withUnsafeBytes(of: stackCommit) { data.append(contentsOf: $0) }
        let heapReserve: UInt64 = 0x100000
        withUnsafeBytes(of: heapReserve) { data.append(contentsOf: $0) }
        let heapCommit: UInt64 = 0x1000
        withUnsafeBytes(of: heapCommit) { data.append(contentsOf: $0) }

        // Loader flags
        let loaderFlags: UInt32 = 0
        withUnsafeBytes(of: loaderFlags) { data.append(contentsOf: $0) }

        // Number of data directory entries
        let numRvaAndSizes: UInt32 = 16
        withUnsafeBytes(of: numRvaAndSizes) { data.append(contentsOf: $0) }

        // 16 empty data directory entries (8 bytes each)
        data.append(Data(count: 16 * 8))

        // Section header (40 bytes)
        let sectionName = ".text\0\0\0"
        data.append(sectionName.data(using: .utf8)!)
        let virtSize: UInt32 = 512
        withUnsafeBytes(of: virtSize) { data.append(contentsOf: $0) }
        let virtAddr: UInt32 = 0x1000
        withUnsafeBytes(of: virtAddr) { data.append(contentsOf: $0) }
        let rawSize: UInt32 = 512
        withUnsafeBytes(of: rawSize) { data.append(contentsOf: $0) }
        let rawAddr: UInt32 = UInt32(data.count + 40)
        withUnsafeBytes(of: rawAddr) { data.append(contentsOf: $0) }
        let relocAddr: UInt32 = 0
        withUnsafeBytes(of: relocAddr) { data.append(contentsOf: $0) }
        let lineAddr: UInt32 = 0
        withUnsafeBytes(of: lineAddr) { data.append(contentsOf: $0) }
        let numReloc: UInt16 = 0
        withUnsafeBytes(of: numReloc) { data.append(contentsOf: $0) }
        let numLine: UInt16 = 0
        withUnsafeBytes(of: numLine) { data.append(contentsOf: $0) }
        let sectionChars: UInt32 = 0x60000020 // code + execute + read
        withUnsafeBytes(of: sectionChars) { data.append(contentsOf: $0) }

        try! data.write(to: url)
        return url
    }

    func testParseMinimalPE() throws {
        let url = writeMinimalPE()
        defer { try? FileManager.default.removeItem(at: url) }

        let pe = try PEFile(url: url)
        XCTAssertEqual(pe.coffFileHeader.machine, 0x8664)
        XCTAssertEqual(pe.coffFileHeader.numberOfSections, 1)
        XCTAssertEqual(pe.sections.count, 1)
        XCTAssertEqual(pe.sections[0].name, ".text")
        XCTAssertEqual(pe.architecture, .x64)
    }

    func testInvalidFileThrows() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("invalid-\(UUID().uuidString).bin")
        try! Data("not a pe file".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertThrowsError(try PEFile(url: url))
    }

    func testNilURLAccepted() throws {
        let pe = try PEFile(url: nil)
        XCTAssertNil(pe)
    }

    func testArchitecture32Bit() throws {
        var data = Data()
        // DOS header
        data.append(contentsOf: [0x4D, 0x5A])
        data.append(Data(count: 58))
        let peOffset: UInt32 = 64
        data.replaceSubrange(0x3C..<0x40, with: withUnsafeBytes(of: peOffset) { Data($0) })

        // PE signature
        data.append(contentsOf: [0x50, 0x45, 0x00, 0x00])

        // COFF header
        let machine: UInt16 = 0x014C // i386
        withUnsafeBytes(of: machine) { data.append(contentsOf: $0) }
        let sections: UInt16 = 0
        withUnsafeBytes(of: sections) { data.append(contentsOf: $0) }
        data.append(Data(count: 16))

        // Optional header PE32
        let magic: UInt16 = 0x010B // PE32
        withUnsafeBytes(of: magic) { data.append(contentsOf: $0) }
        data.append(Data(count: 94)) // rest of PE32 optional header

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pe32-\(UUID().uuidString).exe")
        try! data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let pe = try PEFile(url: url)
        XCTAssertNotNil(pe)
    }

    func testFileHandleExtensions() {
        let url = writeMinimalPE()
        defer { try? FileManager.default.removeItem(at: url) }

        guard let handle = try? FileHandle(forReadingFrom: url) else {
            XCTFail("Could not open file"); return
        }
        defer { try? handle.close() }

        // Verify e_lfanew
        guard let peOffset: UInt32 = handle.extract(UInt32.self, offset: 0x3C) else {
            XCTFail("Could not extract e_lfanew"); return
        }
        XCTAssertEqual(peOffset, 64)

        // Verify PE signature
        guard let sig: UInt32 = handle.extract(UInt32.self, offset: UInt64(peOffset)) else {
            XCTFail("Could not extract PE signature"); return
        }
        XCTAssertEqual(sig.bigEndian, 0x50450000)
    }
}
