import Foundation

enum NavigationTab: String, Identifiable, CaseIterable, Sendable {
    case home
    case agents
    case terminal
    case customizer
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:
            return "Home"
        case .agents:
            return "Agents"
        case .terminal:
            return "Terminal"
        case .customizer:
            return "Style"
        case .settings:
            return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home:
            return "house.fill"
        case .agents:
            return "cpu.fill"
        case .terminal:
            return "terminal.fill"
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
