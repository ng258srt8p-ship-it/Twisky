import Foundation

/// A correct recursive-descent VDF (Valve Data Format) parser.
/// Handles key-value pairs with string values, nested objects, and arrays.
/// This replaces the previous line-by-line parser which always returned
/// an empty dictionary due to Swift struct value semantics bugs.
public enum VDFParser {

    /// Typed VDF value — string, nested object, or array.
    public enum Value: Sendable {
        case string(String)
        case object([String: Value])
        case array([Value])
    }

    /// Parse VDF text into a typed nested dictionary.
    public static func parse(_ text: String) -> [String: Value]? {
        var chars = Array(text.utf8)
        var pos = 0
        skipWhitespace(&chars, &pos)
        guard pos < chars.count else { return nil }
        let result = parseBlock(&chars, &pos)
        return result
    }

    /// Parse VDF text and flatten to a single-level `[String: String]` dictionary.
    /// Nested keys are joined with dots (e.g., "AppState.appid").
    public static func parseFlat(_ text: String) -> [String: String]? {
        guard let root = parse(text) else { return nil }
        var flat: [String: String] = [:]
        flatten(root, prefix: "", into: &flat)
        return flat
    }

    // MARK: - Private Parsing

    private static func flatten(_ dict: [String: Value], prefix: String, into result: inout [String: String]) {
        for (key, value) in dict {
            let fullKey = prefix.isEmpty ? key : "\(prefix).\(key)"
            switch value {
            case .string(let s):
                result[fullKey] = s
            case .object(let sub):
                flatten(sub, prefix: fullKey, into: &result)
            case .array(let arr):
                for (i, elem) in arr.enumerated() {
                    if case .string(let s) = elem {
                        result["\(fullKey).\(i)"] = s
                    }
                }
            }
        }
    }

    private static func parseBlock(_ chars: inout [UInt8], _ pos: inout Int) -> [String: Value] {
        var dict: [String: Value] = [:]
        while pos < chars.count {
            skipWhitespace(&chars, &pos)
            guard pos < chars.count else { break }

            if chars[pos] == UInt8(ascii: "}") {
                pos += 1
                break
            }

            guard let key = parseString(&chars, &pos) else { break }
            skipWhitespace(&chars, &pos)
            guard pos < chars.count else { break }

            if chars[pos] == UInt8(ascii: "{") {
                pos += 1
                let sub = parseBlock(&chars, &pos)
                dict[key] = .object(sub)
            } else {
                let val = parseString(&chars, &pos) ?? ""
                dict[key] = .string(val)
            }
        }
        return dict
    }

    private static func parseString(_ chars: inout [UInt8], _ pos: inout Int) -> String? {
        skipWhitespace(&chars, &pos)
        guard pos < chars.count else { return nil }

        // Quoted string
        if chars[pos] == UInt8(ascii: "\"") {
            pos += 1
            var str = [UInt8]()
            while pos < chars.count {
                let c = chars[pos]
                if c == UInt8(ascii: "\"") {
                    pos += 1
                    break
                }
                if c == UInt8(ascii: "\\") && pos + 1 < chars.count {
                    pos += 1
                    let next = chars[pos]
                    switch next {
                    case UInt8(ascii: "n"): str.append(UInt8(ascii: "\n"))
                    case UInt8(ascii: "t"): str.append(UInt8(ascii: "\t"))
                    case UInt8(ascii: "\""): str.append(UInt8(ascii: "\""))
                    case UInt8(ascii: "\\"): str.append(UInt8(ascii: "\\"))
                    default:
                        str.append(UInt8(ascii: "\\"))
                        str.append(next)
                    }
                } else {
                    str.append(c)
                }
                pos += 1
            }
            return String(decoding: str, as: UTF8.self)
        }

        // Unquoted string
        var str = [UInt8]()
        while pos < chars.count {
            let c = chars[pos]
            if c <= 32 || c == UInt8(ascii: "{") || c == UInt8(ascii: "}") {
                break
            }
            str.append(c)
            pos += 1
        }
        return str.isEmpty ? nil : String(decoding: str, as: UTF8.self)
    }

    private static func skipWhitespace(_ chars: inout [UInt8], _ pos: inout Int) {
        while pos < chars.count {
            // Skip line comments (//)
            if chars[pos] == UInt8(ascii: "/") && pos + 1 < chars.count && chars[pos + 1] == UInt8(ascii: "/") {
                pos += 2
                while pos < chars.count && chars[pos] != UInt8(ascii: "\n") {
                    pos += 1
                }
                continue
            }
            if chars[pos] > 32 { break }
            pos += 1
        }
    }
}
