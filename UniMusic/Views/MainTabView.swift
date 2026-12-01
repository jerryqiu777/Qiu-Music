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

    @EnvironmentObject private var playerManager: AudioPlayerManager

    var body: some View {
        VStack(spacing: 0) {
            // Content area
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .profile:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Persistent Mini Music Player directly above the bottom tab bar
            MiniPlayerBar(onTap: {
                showNowPlaying = true
            })

            // Bottom Tab Bar: strictly "首页" and "我的"
            HStack(spacing: 0) {
                ForEach(MainTab.allCases, id: \.self) { tab in
                    Button {
                        selectedTab = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: 20, weight: .semibold))
                            Text(tab.rawValue)
                                .font(.caption2)
                                .fontWeight(selectedTab == tab ? .semibold : .regular)
                        }
                        .foregroundColor(selectedTab == tab ? .accentColor : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(.ultraThinMaterial)
            .overlay(alignment: .top) {
                Divider()
            }
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingSheet()
        }
    }
}
