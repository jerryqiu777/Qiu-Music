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
                } else {
                    collected.append(contentsOf: Self.sampleSearchMatches(keyword: keyword, platform: .spotify))
                }

            case .appleMusic:
                if let live = await PlatformAdapters.searchAppleMusic(query: keyword) {
                    collected.append(contentsOf: live)
                } else {
                    collected.append(contentsOf: Self.sampleSearchMatches(keyword: keyword, platform: .appleMusic))
                }

            case .netease, .qq, .kugou:
                let acc = accounts.account(for: platform)
                if let live = await PlatformAdapters.searchCustomAPI(query: keyword, platform: platform, account: acc) {
                    collected.append(contentsOf: live)
                } else {
                    collected.append(contentsOf: Self.sampleSearchMatches(keyword: keyword, platform: platform))
                }
            }
        }

        searchResults = collected
    }

    // MARK: - Built-in Demo Placeholders (before user connects live accounts/APIs)
    private static func samplePlaylists(for platform: MusicPlatform) -> [Playlist] {
        switch platform {
        case .netease:
            return [
                Playlist(
                    id: "demo_ne_1",
                    title: "每日私人雷达",
                    subtitle: "连接网易云接口后同步你的日推",
                    platform: .netease,
                    tracks: [
                        Track(title: "夜曲（示例）", artist: "华语流行", album: "网易云示例", duration: 226, platform: .netease),
                        Track(title: "晴天（示例）", artist: "华语流行", album: "网易云示例", duration: 269, platform: .netease)
                    ]
                ),
                Playlist(
                    id: "demo_ne_2",
                    title: "深夜写代码 Lo-Fi",
                    subtitle: "网易云 · 轻音乐精选",
                    platform: .netease,
                    tracks: [
                        Track(title: "Midnight Rain（示例）", artist: "Lo-Fi Beats", album: "Focus", duration: 192, platform: .netease)
                    ]
                )
            ]
        case .qq:
            return [
                Playlist(
                    id: "demo_qq_1",
                    title: "QQ音乐 · 热门流行榜",
                    subtitle: "连接 QQ 音乐接口后同步歌单",
                    platform: .qq,
                    tracks: [
                        Track(title: "稻香（示例）", artist: "华语经典", album: "QQ音乐示例", duration: 223, platform: .qq),
                        Track(title: "七里香（示例）", artist: "华语经典", album: "QQ音乐示例", duration: 299, platform: .qq)
                    ]
                ),
                Playlist(
                    id: "demo_qq_2",
                    title: "通勤节奏电台",
                    subtitle: "QQ音乐 · 每日推荐",
                    platform: .qq,
                    tracks: [
                        Track(title: "City Lights（示例）", artist: "Synth Pop", album: "Commute", duration: 210, platform: .qq)
                    ]
                )
            ]
        case .kugou:
            return [
                Playlist(
                    id: "demo_kg_1",
                    title: "酷狗 TOP500 精选",
                    subtitle: "连接酷狗接口后同步榜单",
                    platform: .kugou,
                    tracks: [
                        Track(title: "蓝莲花（示例）", artist: "经典摇滚", album: "酷狗示例", duration: 271, platform: .kugou),
                        Track(title: "曾经的你（示例）", artist: "经典摇滚", album: "酷狗示例", duration: 261, platform: .kugou)
                    ]
                ),
                Playlist(
                    id: "demo_kg_2",
                    title: "车载 DJ 律动",
                    subtitle: "酷狗 · 动感节拍",
                    platform: .kugou,
                    tracks: [
                        Track(title: "Highway Drive（示例）", artist: "Electro Mix", album: "Drive", duration: 205, platform: .kugou)
                    ]
                )
            ]
        case .appleMusic:
            return [
                Playlist(
                    id: "demo_am_1",
                    title: "Apple Music · 今日热播",
                    subtitle: "在「我的」授权 Apple Music 同步",
                    platform: .appleMusic,
                    tracks: [
                        Track(title: "Spatial Pop Mix（示例）", artist: "Apple Music 精选", album: "Today's Hits", duration: 215, platform: .appleMusic)
                    ]
                ),
                Playlist(
                    id: "demo_am_2",
                    title: "纯净专注纯音乐",
                    subtitle: "Apple Music · 空间音频",
                    platform: .appleMusic,
                    tracks: [
                        Track(title: "Nordic Piano（示例）", artist: "Classical Focus", album: "Pure Focus", duration: 184, platform: .appleMusic)
                    ]
                )
            ]
        case .spotify:
            return [
                Playlist(
                    id: "demo_sp_1",
                    title: "Discover Weekly",
                    subtitle: "在「我的」登录 Spotify 同步推荐",
                    platform: .spotify,
                    tracks: [
                        Track(title: "Indie Sunset（示例）", artist: "Spotify Radar", album: "Discover", duration: 204, platform: .spotify)
                    ]
                ),
                Playlist(
                    id: "demo_sp_2",
                    title: "Global Top 50",
                    subtitle: "Spotify · 全球热榜",
                    platform: .spotify,
                    tracks: [
                        Track(title: "Neon Pulse（示例）", artist: "Global Charts", album: "Top 50", duration: 198, platform: .spotify)
                    ]
                )
            ]
        case .local:
            return []
        }
    }

    private static func sampleSearchMatches(keyword: String, platform: MusicPlatform) -> [Track] {
        let allDemoTracks = samplePlaylists(for: platform).flatMap(\.tracks)
        let filtered = allDemoTracks.filter {
            $0.title.localizedCaseInsensitiveContains(keyword) ||
            $0.artist.localizedCaseInsensitiveContains(keyword)
        }
        if !filtered.isEmpty {
            return filtered
        }
        return [
            Track(
                id: "demo_search_\(platform.rawValue)_\(keyword)",
                title: "\(keyword)（\(platform.displayName)未配置接口）",
                artist: "前往「我的」绑定 \(platform.fullName) 获取真实音源",
                album: platform.fullName,
                duration: 0,
                platform: platform
            )
        ]
    }
}
