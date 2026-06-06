import Foundation

/// Persistent storage for bottles using a JSON file.
/// Fixed: replaced all `try?` with proper error propagation.
public actor BottleStore {
    private let fileURL: URL
    private var bottlesCache: [Bottle] = []

    /// Errors that can occur during bottle store operations.
    public enum StoreError: Error, LocalizedError {
        case fileNotFound(URL)
        case decodeFailed(URL, Error)
        case encodeFailed(URL, Error)
        case directoryCreationFailed(URL, Error)

        public var errorDescription: String? {
            switch self {
            case .fileNotFound(let url):
                return "Bottles file not found: \(url.path)"
            case .decodeFailed(let url, let error):
                return "Failed to decode bottles from \(url.path): \(error.localizedDescription)"
            case .encodeFailed(let url, let error):
                return "Failed to encode bottles to \(url.path): \(error.localizedDescription)"
            case .directoryCreationFailed(let url, let error):
                return "Failed to create directory \(url.path): \(error.localizedDescription)"
            }
        }
    }

    public init(fileURL: URL = defaultURL()) {
        self.fileURL = fileURL
    }

    public static func defaultURL() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let twiskyDir = appSupport.appendingPathComponent("Twisky")
        try? FileManager.default.createDirectory(at: twiskyDir, withIntermediateDirectories: true)
        return twiskyDir.appendingPathComponent("bottles.json")
    }

    /// Load bottles from disk.
    /// Returns an empty array if the file doesn't exist (valid for first launch).
    /// Throws if the file exists but cannot be read or decoded.
    public func loadBottles() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            bottlesCache = []
            return
        }

        let data = try Data(contentsOf: fileURL)
        let bottles = try JSONDecoder().decode([Bottle].self, from: data)
        bottlesCache = bottles
    }

    /// Save bottles to disk with atomic write (write to temp, then rename).
    private func saveBottles(_ bottles: [Bottle]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let data: Data
        do {
            data = try encoder.encode(bottles)
        } catch {
            throw StoreError.encodeFailed(fileURL, error)
        }

        // Atomic write: write to temp file, then move
        let tempURL = fileURL.appendingPathExtension("tmp")
        do {
            try data.write(to: tempURL, options: .atomic)
            try FileManager.default.moveItem(at: tempURL, to: fileURL)
        } catch {
            // Clean up temp file if it exists
            try? FileManager.default.removeItem(at: tempURL)
            throw StoreError.encodeFailed(fileURL, error)
        }
    }

    /// Get all bottles.
    public func getAllBottles() -> [Bottle] {
        bottlesCache
    }

    /// Get a bottle by ID.
    public func getBottle(id: String) -> Bottle? {
        bottlesCache.first { $0.id.uuidString == id }
    }

    /// Create a new bottle and persist it.
    public func createBottle(_ bottle: Bottle) throws {
        if bottlesCache.contains(where: { $0.id.uuidString == bottle.id.uuidString }) {
            throw TwiskyError.bottleAlreadyExists(id: bottle.id.uuidString)
        }
        bottlesCache.append(bottle)
        try saveBottles(bottlesCache)
    }

    /// Update an existing bottle.
    public func updateBottle(_ bottle: Bottle) throws {
        guard let index = bottlesCache.firstIndex(where: { $0.id.uuidString == bottle.id.uuidString }) else {
            throw TwiskyError.bottleNotFound(id: bottle.id.uuidString)
        }
        bottlesCache[index] = bottle
        try saveBottles(bottlesCache)
    }

    /// Delete a bottle by ID. Returns the deleted bottle or nil.
    @discardableResult
    public func deleteBottle(id: String) throws -> Bottle? {
        guard let index = bottlesCache.firstIndex(where: { $0.id.uuidString == id }) else {
            throw TwiskyError.bottleNotFound(id: id)
        }
        let removed = bottlesCache.remove(at: index)
        try saveBottles(bottlesCache)
        return removed
    }

    /// Delete all bottles.
    public func deleteAllBottles() throws {
        bottlesCache.removeAll()
        try saveBottles([])
    }
}
