import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var localMusicManager: LocalMusicManager
    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var aggregator: MusicAggregatorService

    @State private var searchText: String = ""
    @State private var selectedPlatformFilter: SearchPlatformFilter = .all
    @State private var isSearchActive: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Top Search Bar + Platform Selector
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
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)

                        if isSearchActive {
                            Button("搜索") {
                                triggerSearch()
                            }
                            .fontWeight(.semibold)
                        }
                    }

                    // Platform selector chips for searching specific platforms
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SearchPlatformFilter.allOptions) { option in
                                let isSelected = selectedPlatformFilter == option
                                Button {
                                    selectedPlatformFilter = option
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
                                            .fontWeight(isSelected ? .semibold : .regular)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(isSelected ? chipColor(for: option) : Color(.secondarySystemBackground))
                                    .foregroundColor(isSelected ? .white : .primary)
                                    .cornerRadius(16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)
                .background(Color(.systemBackground))

                Divider()

                // Main Scrollable Content: either Search Results or Platform Recommended Playlists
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
        }
    }

    private var searchResultsView: some View {
        Group {
            if aggregator.isSearching {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("正在 \(selectedPlatformFilter.title) 搜索...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if aggregator.searchResults.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("点击键盘搜索或切换上方平台查看结果")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(aggregator.searchResults) { track in
                    Button {
                        playerManager.play(
                            track: track,
                            in: aggregator.searchResults,
                            accountStore: accountStore
                        )
                    } label: {
                        TrackRowView(track: track)
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }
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
                                if platform != .local {
                                    let connected = accountStore.account(for: platform).isConnected
                                    Text(connected ? "已同步" : "示例")
                                        .font(.caption2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(connected ? platform.brandColor.opacity(0.15) : Color(.secondarySystemBackground))
                                        .foregroundColor(connected ? platform.brandColor : .secondary)
                                        .cornerRadius(8)
                                }
                            }
                            .padding(.horizontal, 16)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(playlists) { playlist in
                                        NavigationLink {
                                            PlaylistDetailView(playlist: playlist)
                                        } label: {
                                            PlaylistCardView(playlist: playlist)
                                        }
                                        .buttonStyle(.plain)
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
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [
                                playlist.platform.brandColor.opacity(0.85),
                                playlist.platform.brandColor.opacity(0.45)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 146, height: 146)
                    .overlay {
                        if let coverURL = playlist.coverURL {
                            AsyncImage(url: coverURL) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Image(systemName: playlist.platform.iconName)
                                    .font(.system(size: 36))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                            .frame(width: 146, height: 146)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        } else {
                            Image(systemName: playlist.platform.iconName)
                                .font(.system(size: 38))
                                .foregroundColor(.white.opacity(0.9))
                        }
                    }

                Text(playlist.platform.displayName)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(.black.opacity(0.45))
                    .foregroundColor(.white)
                    .cornerRadius(8)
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
        .frame(width: 146)
    }
}

struct TrackRowView: View {
    let track: Track
    @EnvironmentObject private var playerManager: AudioPlayerManager

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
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
        .padding(.vertical, 4)
    }
}
