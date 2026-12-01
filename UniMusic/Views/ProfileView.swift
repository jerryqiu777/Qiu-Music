import SwiftUI
import UniformTypeIdentifiers

struct ProfileView: View {
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var localMusicManager: LocalMusicManager
    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var aggregator: MusicAggregatorService

    @State private var selectedLoginPlatform: MusicPlatform?
    @State private var showFileImporter: Bool = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(MusicPlatform.allCases) { platform in
                        if platform == .local {
                            Button {
                                showFileImporter = true
                            } label: {
                                HStack(spacing: 12) {
                                    platformBadge(platform)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(platform.fullName)
                                            .foregroundColor(.primary)
                                        Text("已导入 \(localMusicManager.tracks.count) 首本地音频（MP3/M4A/FLAC/WAV）")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Text("导入")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundColor(platform.brandColor)
                                }
                            }
                        } else {
                            let acc = accountStore.account(for: platform)
                            Button {
                                selectedLoginPlatform = platform
                            } label: {
                                HStack(spacing: 12) {
                                    platformBadge(platform)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(platform.fullName)
                                            .foregroundColor(.primary)
                                        Text(statusText(for: platform, account: acc))
                                            .font(.caption)
                                            .foregroundColor(acc.isConnected ? .green : .secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("音乐平台账号")
                } footer: {
                    Text("网易云 / QQ音乐 / 酷狗支持在软件内直接打开官方网页版登录并保存登录态；Spotify 支持一键 OAuth 授权登录；本地音频可直接导入后台播放。")
                }

                if !localMusicManager.tracks.isEmpty {
                    Section("本地曲库（\(localMusicManager.tracks.count)）") {
                        ForEach(localMusicManager.tracks) { track in
                            Button {
                                playerManager.play(
                                    track: track,
                                    in: localMusicManager.tracks,
                                    accountStore: accountStore
                                )
                            } label: {
                                TrackRowView(track: track)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                localMusicManager.deleteTrack(localMusicManager.tracks[index])
                            }
                        }
                    }
                }

                Section("我的收藏（\(accountStore.favorites.count)）") {
                    if accountStore.favorites.isEmpty {
                        Text("播放歌曲时点击红心即可收藏到这里")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(accountStore.favorites) { track in
                            Button {
                                playerManager.play(
                                    track: track,
                                    in: accountStore.favorites,
                                    accountStore: accountStore
                                )
                            } label: {
                                TrackRowView(track: track)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !accountStore.recentlyPlayed.isEmpty {
                    Section("最近播放") {
                        ForEach(accountStore.recentlyPlayed.prefix(10)) { track in
                            Button {
                                playerManager.play(
                                    track: track,
                                    in: accountStore.recentlyPlayed,
                                    accountStore: accountStore
                                )
                            } label: {
                                TrackRowView(track: track)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("我的")
            .sheet(item: $selectedLoginPlatform) { platform in
                PlatformLoginSheet(platform: platform)
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    Task {
                        await localMusicManager.importFiles(urls: urls)
                        await aggregator.refreshAllRecommendations(
                            accounts: accountStore,
                            localTracks: localMusicManager.tracks
                        )
                    }
                }
            }
        }
    }

    private func statusText(for platform: MusicPlatform, account: PlatformAccount) -> String {
        if account.isConnected {
            return account.username.isEmpty ? "已登录" : "已登录：\(account.username)"
        }
        if platform.supportsEmbeddedWebPlayer {
            return "未登录 · 点击打开官方网页版登录"
        }
        return "未登录 · 点击授权账号"
    }

    private func platformBadge(_ platform: MusicPlatform) -> some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(platform.brandColor.opacity(0.15))
            .frame(width: 38, height: 38)
            .overlay {
                Image(systemName: platform.iconName)
                    .foregroundColor(platform.brandColor)
            }
    }
}
