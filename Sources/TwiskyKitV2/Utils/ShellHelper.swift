import Foundation

/// Utility for shell argument handling.
enum ShellHelper {
    /// Quote a single argument for safe shell interpolation.
    /// Uses single quotes; escapes any existing single quotes.
    static func quote(_ arg: String) -> String {
        let escaped = arg.replacingOccurrences(of: "'", with: "'\\''")
        return "'\(escaped)'"
    }

    /// Tokenize a command-line argument string respecting quoted sections.
    /// Handles both single and double quotes.
    /// - Parameter arguments: A string like `"C:\Program Files\Game\game.exe" --arg "hello world"`
    /// - Returns: An array of tokens with quotes stripped: `["C:\\Program Files\\Game\\game.exe", "--arg", "hello world"]`
    static func tokenize(_ arguments: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var inQuotes: Character? = nil
        var escapeNext = false

        for char in arguments {
            if escapeNext {
                current.append(char)
                escapeNext = false
                continue
            }

            if char == "\\" {
                escapeNext = true
                continue
            }

            if inQuotes != nil {
                if char == inQuotes {
                    inQuotes = nil
                } else {
                    current.append(char)
                }
            } else {
                if char == "\"" || char == "'" {
                    inQuotes = char
                } else if char == " " || char == "\t" {
                    if !current.isEmpty {
                        tokens.append(current)
                        current = ""
                    }
                } else {
                    current.append(char)
                }
            }
        }

        if !current.isEmpty {
            tokens.append(current)
        }

        return tokens
    }
}
