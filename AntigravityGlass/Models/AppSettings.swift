import SwiftUI

enum BackgroundPatternStyle: String, Identifiable, CaseIterable, Sendable {
    case dotClouds = "dot_clouds"
    case terminalGrid = "terminal_grid"
    case pureMatteBlack = "pure_matte_black"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dotClouds:
            return "Dot Clouds"
        case .terminalGrid:
            return "Subtle Terminal Grid"
        case .pureMatteBlack:
            return "Pure Matte Black"
        }
    }

    var shortTitle: String {
        switch self {
        case .dotClouds:
            return "Clouds"
        case .terminalGrid:
            return "Grid"
        case .pureMatteBlack:
            return "Matte"
        }
    }

    var systemImage: String {
        switch self {
        case .dotClouds:
            return "cloud.fill"
        case .terminalGrid:
            return "squareshape.split.3x3"
        case .pureMatteBlack:
            return "moon.fill"
        }
    }
}

enum AccentTheme: String, Identifiable, CaseIterable, Sendable {
    case googleBlue = "google_blue"
    case egyptianBlue = "egyptian_blue"
    case warmGold = "warm_gold"
    case minimalWhite = "minimal_white"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .googleBlue:
            return "Google Blue"
        case .egyptianBlue:
            return "Egyptian Blue"
        case .warmGold:
            return "Warm Gold"
        case .minimalWhite:
            return "Minimal White"
        }
    }

    var hexString: String {
        switch self {
        case .googleBlue:
            return "#4285F4"
        case .egyptianBlue:
            return "#1034A6"
        case .warmGold:
            return "#E5B85B"
        case .minimalWhite:
            return "#F2F4F8"
        }
    }

    var rgbComponents: (r: Double, g: Double, b: Double) {
        switch self {
        case .googleBlue:
            return (0.259, 0.522, 0.957)
        case .egyptianBlue:
            return (0.063, 0.204, 0.651)
        case .warmGold:
            return (0.898, 0.722, 0.357)
        case .minimalWhite:
            return (0.949, 0.957, 0.973)
        }
    }

    var color: Color {
        let rgb = rgbComponents
        return Color(red: rgb.r, green: rgb.g, blue: rgb.b)
    }

    var highlightColor: Color {
        switch self {
        case .egyptianBlue:
            return Color(red: 0.294, green: 0.486, blue: 0.961)
        case .googleBlue:
            return Color(red: 0.412, green: 0.635, blue: 0.988)
        case .warmGold:
            return Color(red: 0.949, green: 0.808, blue: 0.494)
        case .minimalWhite:
            return Color.white
        }
    }
}

enum TypographyStyle: String, Identifiable, CaseIterable, Sendable {
    case sfPro = "sf_pro"
    case sfProRounded = "sf_pro_rounded"
    case monospace = "monospace"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sfPro:
            return "System SF Pro"
        case .sfProRounded:
            return "SF Pro Rounded"
        case .monospace:
            return "Monospace"
        }
    }

    var shortTitle: String {
        switch self {
        case .sfPro:
            return "SF Pro"
        case .sfProRounded:
            return "Rounded"
        case .monospace:
            return "Mono"
        }
    }

    var fontDesign: Font.Design {
        switch self {
        case .sfPro:
            return .default
        case .sfProRounded:
            return .rounded
        case .monospace:
            return .monospaced
        }
    }

    var cssFontFamily: String {
        switch self {
        case .sfPro:
            return "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Google Sans', sans-serif"
        case .sfProRounded:
            return "ui-rounded, 'SF Pro Rounded', -apple-system, BlinkMacSystemFont, sans-serif"
        case .monospace:
            return "ui-monospace, 'SF Mono', Menlo, Monaco, monospace"
        }
    }
}

@MainActor
final class AppSettings: ObservableObject {
    @AppStorage("ag.dotCloudsEnabled") var dotCloudsEnabled: Bool = true
    @AppStorage("ag.dotOpacity") var dotOpacity: Double = 0.62
    @AppStorage("ag.driftSpeed") var driftSpeed: Double = 0.85
    @AppStorage("ag.cloudDensity") var cloudDensity: Double = 0.75
    @AppStorage("ag.tintCloudsWithAccent") var tintCloudsWithAccent: Bool = false
    @AppStorage("ag.backgroundStyle") var backgroundStyleRaw: String = BackgroundPatternStyle.dotClouds.rawValue
    @AppStorage("ag.accentTheme") var accentThemeRaw: String = AccentTheme.googleBlue.rawValue
    @AppStorage("ag.typographyStyle") var typographyStyleRaw: String = TypographyStyle.sfPro.rawValue
    @AppStorage("ag.glassIntensity") var glassIntensity: Double = 0.78
    @AppStorage("ag.selectedModelID") var selectedModelID: String = AIModelOption.gemini25Pro.rawValue
    @AppStorage("ag.faceIDLockEnabled") var faceIDLockEnabled: Bool = false
    @AppStorage("ag.hapticsEnabled") var hapticsEnabled: Bool = true

    var backgroundStyle: BackgroundPatternStyle {
        get { BackgroundPatternStyle(rawValue: backgroundStyleRaw) ?? .dotClouds }
        set {
            backgroundStyleRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var accentTheme: AccentTheme {
        get { AccentTheme(rawValue: accentThemeRaw) ?? .googleBlue }
        set {
            accentThemeRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var typographyStyle: TypographyStyle {
        get { TypographyStyle(rawValue: typographyStyleRaw) ?? .sfPro }
        set {
            typographyStyleRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var selectedModel: AIModelOption {
        get { AIModelOption(rawValue: selectedModelID) ?? .gemini25Pro }
        set {
            selectedModelID = newValue.rawValue
            objectWillChange.send()
        }
    }

    var accentColor: Color { accentTheme.color }
    var accentHighlightColor: Color { accentTheme.highlightColor }
    var fontDesign: Font.Design { typographyStyle.fontDesign }

    var shouldShowAnimatedCanvas: Bool {
        dotCloudsEnabled && backgroundStyle != .pureMatteBlack
    }

    func resetAppearanceToDefaults() {
        dotCloudsEnabled = true
        dotOpacity = 0.62
        driftSpeed = 0.85
        cloudDensity = 0.75
        tintCloudsWithAccent = false
        backgroundStyle = .dotClouds
        accentTheme = .googleBlue
        typographyStyle = .sfPro
        glassIntensity = 0.78
    }
}
