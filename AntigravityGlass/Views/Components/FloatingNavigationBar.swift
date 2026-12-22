import SwiftUI

struct FloatingNavigationBar: View {
    @ObservedObject var settings: AppSettings
    @Binding var selectedTab: NavigationTab
    let onTap: (NavigationTab) -> Void

    @Namespace private var activeIndicatorNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(NavigationTab.allCases) { tab in
                let isActive = !tab.isSheetAction && selectedTab == tab

                Button {
                    HapticManager.impact(.soft, enabled: settings.hapticsEnabled)
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        onTap(tab)
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: isActive ? .semibold : .medium))
                            .symbolEffect(.bounce.up, value: isActive)
                        Text(tab.title)
                            .font(.system(size: 10, weight: isActive ? .semibold : .medium, design: settings.fontDesign))
                            .lineLimit(1)
                    }
                    .foregroundStyle(
                        isActive
                            ? Color.white
                            : Color.white.opacity(0.62)
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if isActive {
                            Capsule()
                                .fill(settings.accentColor.opacity(0.32))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
                                )
                                .matchedGeometryEffect(id: "activeTabPill", in: activeIndicatorNamespace)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: Capsule(),
            interactive: true
        )
        .padding(.horizontal, 16)
    }
}
