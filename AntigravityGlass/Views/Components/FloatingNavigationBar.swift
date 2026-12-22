import SwiftUI

struct FloatingNavigationBar: View {
    @ObservedObject var settings: AppSettings
    @Binding var selectedTab: NavigationTab
    let onTap: (NavigationTab) -> Void

    @Namespace private var activeIndicatorNamespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(NavigationTab.allCases) { tab in
                let isActive = !tab.isSheetAction && selectedTab == tab

                Button {
                    HapticManager.impact(.soft, enabled: settings.hapticsEnabled)
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        onTap(tab)
                    }
                } label: {
                    VStack(spacing: 2.5) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: isActive ? .semibold : .medium))
                            .symbolEffect(.bounce.up, value: isActive)
                        Text(tab.title)
                            .font(.system(size: 9.5, weight: isActive ? .semibold : .medium, design: settings.fontDesign))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .foregroundStyle(isActive ? Color.white : Color.white.opacity(0.60))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        if isActive {
                            Capsule()
                                .fill(settings.accentColor.opacity(0.28))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5)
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
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .frame(height: 56)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: Capsule(),
            interactive: true
        )
        .padding(.horizontal, 14)
    }
}
