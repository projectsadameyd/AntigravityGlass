import Foundation

enum NavigationTab: String, Identifiable, CaseIterable, Sendable {
    case chat
    case agents
    case remote
    case customizer
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chat:
            return "Chat"
        case .agents:
            return "Agents"
        case .remote:
            return "Remote"
        case .customizer:
            return "Style"
        case .settings:
            return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .chat:
            return "bubble.left.and.text.bubble.right.fill"
        case .agents:
            return "cpu.fill"
        case .remote:
            return "macbook.and.iphone"
        case .customizer:
            return "slider.horizontal.3"
        case .settings:
            return "gearshape.fill"
        }
    }

    var isSheetAction: Bool {
        self == .customizer || self == .settings
    }
}
