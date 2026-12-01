import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var localMusicManager: LocalMusicManager
    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var aggregator: MusicAggregatorService

    @State private var searchText: String = ""
    @State private var selectedPlatformFilter: SearchPlatformFilter = .all
    @State private var isSearchActive: Bool = false
    @State private var activeWebRequest: WebPlayerRequest?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Top Liquid Glass Search Bar + Platform Selector
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.secondary)
                            TextField("搜索歌曲、歌手、专辑...", text: $searchText)
                                .textInputAutocapitalization(.never)
                                .disableAutocorrection(true)
                                .submitLabel(.search)
                                .onSubmit {
                                    triggerSearch()
                                }
                                .onChange(of: searchText) { newValue in
                                    isSearchActive = !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    if !isSearchActive {
                                        aggregator.searchResults = []
                                    }
                                }

                            if !searchText.isEmpty {
                                Button {
                                    searchText = ""
                                    isSearchActive = false
                                    aggregator.searchResults = []
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .liquidGlassCapsule(interactive: false)

                        if isSearchActive {
                            Button("搜索") {
                                triggerSearch()
                            }
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .liquidGlassCapsule(interactive: true, tint: .accentColor)
                        }
                    }

                    // Platform selector chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SearchPlatformFilter.allOptions) { option in
                                let isSelected = selectedPlatformFilter == option
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                        selectedPlatformFilter = option
                                    }
                                    if isSearchActive {
                                        triggerSearch()
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        if case .platform(let p) = option {
                                            Image(systemName: p.iconName)
                                                .font(.caption2)
                                        }
                                        Text(option.title)
                                            .font(.caption)
                                            .fontWeight(isSelected ? .semibold : .medium)
                                    }
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .foregroundColor(isSelected ? .white : .primary)
                                    .background {
                                        if isSelected {
                                            Capsule().fill(chipColor(for: option).gradient)
                                        }
                                    }
                                    .liquidGlassCapsule(
                                        interactive: true,
                                        tint: isSelected ? chipColor(for: option) : nil
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

                if isSearchActive {
                    searchResultsView
                } else {
                    recommendationsFeedView
                }
            }
            .navigationTitle("发现音乐")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            await aggregator.refreshAllRecommendations(
                                accounts: accountStore,
                                localTracks: localMusicManager.tracks
                            )
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .sheet(item: $activeWebRequest) { req in
                PlatformWebPlayerSheet(request: req)
            }
        }
    }

    private var searchResultsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Direct Official Web Search Buttons for Online Platforms
                let webTargets: [MusicPlatform] = {
                    switch selectedPlatformFilter {
                    case .all:
                        return [.netease, .qq, .kugou, .spotify, .appleMusic]
                    case .platform(let p):
                        return p == .local ? [] : [p]
                    }
                }()

                if !webTargets.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("在官方网页版直接搜索并播放")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(webTargets) { platform in
                                    Button {
                                        if let url = platform.officialSearchURL(query: searchText) {
                                            activeWebRequest = WebPlayerRequest(
                                                platform: platform,
                                                initialURL: url,
                                                title: "\(platform.displayName) · 搜索"
                                            )
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: platform.iconName)
                                                .foregroundColor(platform.brandColor)
                                            Text("在\(platform.displayName)搜「\(searchText)」")
                                                .font(.caption)
                                                .fontWeight(.semibold)
                                                .lineLimit(1)
                                            Image(systemName: "arrow.up.right")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .liquidGlassCapsule(interactive: true, tint: platform.brandColor)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }

                // Native API & Local Search Results
                if aggregator.isSearching {
                    HStack {
                        Spacer()
                        ProgressView("正在搜索...")
                        Spacer()
                    }
                    .padding(.top, 24)
                } else if !aggregator.searchResults.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("原生可直连结果（本地 / 已授权 API）")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 16)

                        LazyVStack(spacing: 8) {
                            ForEach(aggregator.searchResults) { track in
                                Button {
                                    playerManager.play(
                                        track: track,
                                        in: aggregator.searchResults,
                                        accountStore: accountStore
                                    )
                                } label: {
                                    TrackRowView(track: track)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .liquidGlassRoundedRect(cornerRadius: 16, interactive: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                } else {
                    Text("本地与已授权 API 暂无匹配结果，可直接点上方胶囊进入对应平台官方网页搜歌播放。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }
            }
            .padding(.vertical, 12)
        }
    }

    private var recommendationsFeedView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                let platformsToShow: [MusicPlatform] = {
                    switch selectedPlatformFilter {
                    case .all:
                        return MusicPlatform.allCases
                    case .platform(let p):
                        return [p]
                    }
                }()

                ForEach(platformsToShow) { platform in
                    let playlists = aggregator.recommendationsByPlatform[platform] ?? []
                    if !playlists.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: platform.iconName)
                                    .foregroundColor(platform.brandColor)
                                Text("\(platform.fullName) · 推荐歌单")
                                    .font(.headline)
                                Spacer()
                                if let webURL = platform.officialHomeURL {
                                    Button {
                                        activeWebRequest = WebPlayerRequest(
                                            platform: platform,
                                            initialURL: webURL,
                                            title: platform.fullName
                                        )
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text("进入网页版")
                                            Image(systemName: "chevron.right")
                                        }
                                        .font(.caption2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(platform.brandColor)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .liquidGlassCapsule(interactive: true, tint: platform.brandColor)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(playlists) { playlist in
                                        if playlist.tracks.isEmpty, let webURL = platform.officialHomeURL {
                                            Button {
                                                activeWebRequest = WebPlayerRequest(
                                                    platform: platform,
                                                    initialURL: webURL,
                                                    title: playlist.title
                                                )
                                            } label: {
                                                PlaylistCardView(playlist: playlist)
                                            }
                                            .buttonStyle(.plain)
                                        } else {
                                            NavigationLink {
                                                PlaylistDetailView(playlist: playlist)
                                            } label: {
                                                PlaylistCardView(playlist: playlist)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 16)
        }
        .refreshable {
            localMusicManager.reloadLocalTracks()
            await aggregator.refreshAllRecommendations(
                accounts: accountStore,
                localTracks: localMusicManager.tracks
            )
        }
    }

    private func triggerSearch() {
        Task {
            await aggregator.search(
                query: searchText,
                filter: selectedPlatformFilter,
                accounts: accountStore,
                localTracks: localMusicManager.tracks
            )
        }
    }

    private func chipColor(for option: SearchPlatformFilter) -> Color {
        switch option {
        case .all: return .accentColor
        case .platform(let p): return p.brandColor
        }
    }
}

struct PlaylistCardView: View {
    let playlist: Playlist

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                playlist.platform.brandColor.opacity(0.90),
                                playlist.platform.brandColor.opacity(0.45)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 150, height: 150)
                    .overlay {
                        if let coverURL = playlist.coverURL {
                            AsyncImage(url: coverURL) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Image(systemName: playlist.platform.iconName)
                                    .font(.system(size: 38))
                                    .foregroundColor(.white.opacity(0.88))
                            }
                            .frame(width: 150, height: 150)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        } else {
                            Image(systemName: playlist.platform.iconName)
                                .font(.system(size: 40))
                                .foregroundColor(.white.opacity(0.92))
                        }
                    }
                    .shadow(color: playlist.platform.brandColor.opacity(0.24), radius: 10, y: 6)

                Text(playlist.platform.displayName)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .foregroundColor(.white)
                    .liquidGlassCapsule(interactive: false)
                    .padding(8)
            }

            Text(playlist.title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .lineLimit(1)

            Text(playlist.subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(width: 150)
    }
}

struct TrackRowView: View {
    let track: Track
    @EnvironmentObject private var playerManager: AudioPlayerManager

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(track.platform.brandColor.opacity(0.16))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: playerManager.currentTrack?.id == track.id ? "waveform" : track.platform.iconName)
                        .foregroundColor(track.platform.brandColor)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(playerManager.currentTrack?.id == track.id ? .accentColor : .primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(track.platform.displayName)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(track.platform.brandColor.opacity(0.14))
                        .foregroundColor(track.platform.brandColor)
                        .cornerRadius(4)
                    Text(track.artist)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(track.formattedDuration)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}
