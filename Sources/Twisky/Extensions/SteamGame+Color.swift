import SwiftUI
import TwiskyKit

extension APIType {
    var color: Color {
        switch self {
        case .dx9: .orange
        case .dx10: .teal
        case .dx11: .blue
        case .dx12: .purple
        case .vulkan: .red
        }
    }
}

extension SteamGame {
    var apiTintColor: Color {
        apiType.color
    }
}
