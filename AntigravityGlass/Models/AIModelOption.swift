import Foundation

enum AIModelOption: String, Identifiable, Hashable, CaseIterable, Sendable {
    case gemini25Pro = "gemini-2.5-pro"
    case gemini25Flash = "gemini-2.5-flash"
    case antigravityUltra = "antigravity-ultra"
    case customAgent = "custom-agent"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gemini25Pro:
            return "Gemini 2.5 Pro"
        case .gemini25Flash:
            return "Gemini 2.5 Flash"
        case .antigravityUltra:
            return "Antigravity Ultra"
        case .customAgent:
            return "Custom Agent"
        }
    }

    var shortName: String {
        switch self {
        case .gemini25Pro:
            return "2.5 Pro"
        case .gemini25Flash:
            return "2.5 Flash"
        case .antigravityUltra:
            return "Ultra"
        case .customAgent:
            return "Custom"
        }
    }

    var subtitle: String {
        switch self {
        case .gemini25Pro:
            return "Deep reasoning & complex coding"
        case .gemini25Flash:
            return "Low-latency rapid execution"
        case .antigravityUltra:
            return "Maximum capability & multi-step agents"
        case .customAgent:
            return "User-defined agent profile"
        }
    }

    var systemImage: String {
        switch self {
        case .gemini25Pro:
            return "sparkles"
        case .gemini25Flash:
            return "bolt.fill"
        case .antigravityUltra:
            return "atom"
        case .customAgent:
            return "cpu"
        }
    }

    var badgeText: String {
        switch self {
        case .gemini25Pro:
            return "PRO"
        case .gemini25Flash:
            return "FAST"
        case .antigravityUltra:
            return "ULTRA"
        case .customAgent:
            return "AGENT"
        }
    }

    /// Lowercased keywords used by the safe JS bridge to match model options in the web app.
    var matchKeywords: [String] {
        switch self {
        case .gemini25Pro:
            return ["gemini 2.5 pro", "2.5 pro", "pro"]
        case .gemini25Flash:
            return ["gemini 2.5 flash", "2.5 flash", "flash"]
        case .antigravityUltra:
            return ["antigravity ultra", "ultra"]
        case .customAgent:
            return ["custom", "agent"]
        }
    }
}
