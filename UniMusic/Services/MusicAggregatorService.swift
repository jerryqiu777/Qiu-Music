import Foundation
import SwiftUI

@MainActor
final class MusicAggregatorService: ObservableObject {
    @Published var recommendationsByPlatform: [MusicPlatform: [Playlist]] = [:]
    @Published var searchResults: [Track] = []
    @Published var isLoadingRecommendations: Bool = false
    @Published var isSearching: Bool = false

    func refreshAllRecommendations(accounts: AccountStore, localTracks: [Track]) async {
        isLoadingRecommendations = true
        defer { isLoadingRecommendations = false }

        var result: [MusicPlatform: [Playlist]] = [:]

        for platform in MusicPlatform.allCases {
            switch platform {
            case .local:
                result[.local] = [
                    Playlist(
                        id: "local_all_playlist",
                        title: "全部本地歌曲",
                        subtitle: localTracks.isEmpty ? "前往「我的」导入音频文件" : "共 \(localTracks.count) 首本地音频",
                        platform: .local,
                        tracks: localTracks
                    )
                ]
            case .spotify:
                let acc = accounts.account(for: .spotify)
                if let live = await PlatformAdapters.fetchSpotifyRecommendations(account: acc), !live.isEmpty {
                    result[.spotify] = live
                } else {
                    result[.spotify] = Self.samplePlaylists(for: .spotify)
                }
            case .appleMusic:
                result[.appleMusic] = Self.samplePlaylists(for: .appleMusic)
            case .netease, .qq, .kugou:
                let acc = accounts.account(for: platform)
                if let live = await PlatformAdapters.fetchCustomRecommendations(platform: platform, account: acc), !live.isEmpty {
                    result[platform] = live
                } else {
                    result[platform] = Self.samplePlaylists(for: platform)
                }
            }
        }

        recommendationsByPlatform = result
    }

    func search(
        query: String,
        filter: SearchPlatformFilter,
        accounts: AccountStore,
        localTracks: [Track]
    ) async {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        defer { isSearching = false }

        let targetPlatforms: [MusicPlatform]
        switch filter {
        case .all:
            targetPlatforms = MusicPlatform.allCases
        case .platform(let p):
            targetPlatforms = [p]
        }

        var collected: [Track] = []

        for platform in targetPlatforms {
            switch platform {
            case .local:
                let matched = localTracks.filter {
                    $0.title.localizedCaseInsensitiveContains(keyword) ||
                    $0.artist.localizedCaseInsensitiveContains(keyword) ||
                    $0.album.localizedCaseInsensitiveContains(keyword)
                }
                collected.append(contentsOf: matched)

            case .spotify:
                let acc = accounts.account(for: .spotify)
                if let live = await PlatformAdapters.searchSpotify(query: keyword, account: acc) {
                    collected.append(contentsOf: live)
                }

            case .appleMusic:
                if let live = await PlatformAdapters.searchAppleMusic(query: keyword) {
                    collected.append(contentsOf: live)
                }

            case .netease, .qq, .kugou:
                let acc = accounts.account(for: platform)
                if let live = await PlatformAdapters.searchCustomAPI(query: keyword, platform: platform, account: acc) {
                    collected.append(contentsOf: live)
                }
            }
        }

        searchResults = collected
    }

    private static func samplePlaylists(for platform: MusicPlatform) -> [Playlist] {
        switch platform {
        case .netease:
            return [
                Playlist(
                    id: "demo_ne_1",
                    title: "网易云 · 每日推荐",
                    subtitle: "点击进入网易云官方网页版登录收听",
                    platform: .netease,
                    tracks: []
                ),
                Playlist(
                    id: "demo_ne_2",
                    title: "网易云 · 华语精选",
                    subtitle: "支持在 App 内登录正版账号",
                    platform: .netease,
                    tracks: []
                )
            ]
        case .qq:
            return [
                Playlist(
                    id: "demo_qq_1",
                    title: "QQ音乐 · 流行热歌",
                    subtitle: "点击进入 QQ 音乐官方网页版登录收听",
                    platform: .qq,
                    tracks: []
                ),
                Playlist(
                    id: "demo_qq_2",
                    title: "QQ音乐 · 推荐歌单",
                    subtitle: "支持在 App 内登录正版账号",
                    platform: .qq,
                    tracks: []
                )
            ]
        case .kugou:
            return [
                Playlist(
                    id: "demo_kg_1",
                    title: "酷狗 TOP500",
                    subtitle: "点击进入酷狗官方网页版登录收听",
                    platform: .kugou,
                    tracks: []
                ),
                Playlist(
                    id: "demo_kg_2",
                    title: "酷狗 · 精选歌单",
                    subtitle: "支持在 App 内登录正版账号",
                    platform: .kugou,
                    tracks: []
                )
            ]
        case .appleMusic:
            return [
                Playlist(
                    id: "demo_am_1",
                    title: "Apple Music · 今日热播",
                    subtitle: "前往「我的」授权或打开网页版",
                    platform: .appleMusic,
                    tracks: []
                ),
                Playlist(
                    id: "demo_am_2",
                    title: "Apple Music · 纯净专注",
                    subtitle: "官方曲库推荐",
                    platform: .appleMusic,
                    tracks: []
                )
            ]
        case .spotify:
            return [
                Playlist(
                    id: "demo_sp_1",
                    title: "Discover Weekly",
                    subtitle: "在「我的」一键授权 Spotify 同步",
                    platform: .spotify,
                    tracks: []
                ),
                Playlist(
                    id: "demo_sp_2",
                    title: "Global Top 50",
                    subtitle: "Spotify · 全球热榜",
                    platform: .spotify,
                    tracks: []
                )
            ]
        case .local:
            return []
        }
    }
}
