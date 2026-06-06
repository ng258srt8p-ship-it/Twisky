import Foundation

public struct Porto {
    public static func wrapExposurePatterns(version: Int = 11) throws -> [ExposurePattern] {
        let variants: [ExposurePattern] = [
            .init(id: "clean", label: "Clean Exposure", speedMultiplier: 1.0),
            .init(id: "balanced", label: "Balanced", speedMultiplier: 1.1),
            .init(id: "natural", label: "Natural", speedMultiplier: 1.05)
        ]
        guard !variants.isEmpty else {
            throw PortoError.inputEmpty
        }
        return variants
    }

    public static func transformExposurePatterns(_ patterns: [ExposurePattern]) throws -> [ExposurePattern] {
        guard !patterns.isEmpty else {
            throw PortoError.noPatternsSelected
        }
        return patterns
    }
}

public struct ExposurePattern: Sendable, Identifiable, Equatable, Hashable {
    public let id: String
    public let label: String
    public let speedMultiplier: Double
}

public enum PortoError: Error, Sendable {
    case inputEmpty
    case noPatternsSelected
    case illegalSubapertureSetting
}
