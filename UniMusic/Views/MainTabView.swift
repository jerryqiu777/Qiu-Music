import SwiftUI

enum MainTab: String, CaseIterable {
    case home = "首页"
    case profile = "我的"

    var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab: MainTab = .home
    @State private var showNowPlaying = false
    @Namespace private var tabNamespace

    @EnvironmentObject private var playerManager: AudioPlayerManager

    var body: some View {
        Group {
            switch selectedTab {
            case .home:
                HomeView()
            case .profile:
                ProfileView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                // Floating Liquid Glass Mini Music Player above the bottom tab bar
                MiniPlayerBar(onTap: {
                    showNowPlaying = true
                })
                .padding(.horizontal, 14)

                // Floating Liquid Glass Bottom Tab Bar: strictly "首页" and "我的"
                HStack(spacing: 6) {
                    ForEach(MainTab.allCases, id: \.self) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: tab.iconName)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(tab.rawValue)
                                    .font(.subheadline)
                                    .fontWeight(isSelected ? .semibold : .medium)
                            }
                            .foregroundColor(isSelected ? .accentColor : .primary.opacity(0.75))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(Color.accentColor.opacity(0.16))
                                        .matchedGeometryEffect(id: "activeTabPill", in: tabNamespace)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(5)
                .liquidGlassCapsule(interactive: true)
                .padding(.horizontal, 28)
            }
            .padding(.top, 6)
            .padding(.bottom, 6)
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingSheet()
        }
    }
}
