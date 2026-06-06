import Foundation
import AppKit

extension Program {
    public func icon() -> NSImage? {
        guard let peFile = try? PEFile(url: URL(fileURLWithPath: path)),
              let icon = peFile.bestIcon()
        else {
            return NSImage(systemSymbolName: "app", accessibilityDescription: nil)
        }
        return icon
    }
}
