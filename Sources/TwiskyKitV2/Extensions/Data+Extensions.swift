import Foundation

/// Extension on Data for binary reading helpers used by PE parser and other modules.
extension Data {
    /// Read a 16-bit little-endian integer.
    func getUint16(_ offset: Int) throws -> UInt16 {
        guard offset + 2 <= count else {
            throw TwiskyError.peOutOfBounds("Cannot read UInt16 at offset \(offset); data size is \(count)")
        }
        return self[offset..<offset + 2].withUnsafeBytes { ptr in
            ptr.load(as: UInt16.self).littleEndian
        }
    }

    /// Read a 32-bit little-endian integer.
    func getUint32(_ offset: Int) throws -> UInt32 {
        guard offset + 4 <= count else {
            throw TwiskyError.peOutOfBounds("Cannot read UInt32 at offset \(offset); data size is \(count)")
        }
        return self[offset..<offset + 4].withUnsafeBytes { ptr in
            ptr.load(as: UInt32.self).littleEndian
        }
    }

    /// Read a 64-bit little-endian integer.
    func getUint64(_ offset: Int) throws -> UInt64 {
        guard offset + 8 <= count else {
            throw TwiskyError.peOutOfBounds("Cannot read UInt64 at offset \(offset); data size is \(count)")
        }
        return self[offset..<offset + 8].withUnsafeBytes { ptr in
            ptr.load(as: UInt64.self).littleEndian
        }
    }

    /// Read a null-terminated ASCII string from the given offset.
    func getString(_ offset: Int) throws -> String {
        guard offset >= 0 else {
            throw TwiskyError.peOutOfBounds("Negative offset \(offset) for string read")
        }
        var end = offset
        while end < count {
            let byte = self[end]
            if byte == 0 { break }
            if byte >= 32 && byte <= 126 { // ASCII printable range
                end += 1
            } else {
                break
            }
        }
        return String(decoding: self[offset..<end], as: UTF8.self)
    }

    /// Read a byte slice within bounds.
    func getSlice(_ offset: Int, _ length: Int) throws -> [UInt8] {
        guard offset + length <= count else {
            throw TwiskyError.peOutOfBounds("Cannot read \(length) bytes at offset \(offset); data size is \(count)")
        }
        return Array(self[offset..<offset + length])
    }
}
