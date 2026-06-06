import Foundation

public extension URL {
    var winePrefixPath: String {
        path.appending("/Contents/MacOS")
    }

    var isExecutable: Bool {
        let ext = pathExtension.lowercased()
        return ext == "exe" || ext == "msi" || ext == "bat"
    }
}
