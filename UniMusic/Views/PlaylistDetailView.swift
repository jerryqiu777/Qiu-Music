import SwiftUI

struct PlaylistDetailView: View {
    let playlist: Playlist

    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var accountStore: AccountStore

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(playlist.platform.brandColor.gradient)
                        .frame(width: 92, height: 92)
                        .overlay {
                            Image(systemName: playlist.platform.iconName)
                                .font(.system(size: 34))
                                .foregroundColor(.white)
                        }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(playlist.title)
                            .font(.headline)
                        Text(playlist.subtitle)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(playlist.platform.fullName)
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(playlist.platform.brandColor.opacity(0.15))
                            .foregroundColor(playlist.platform.brandColor)
                            .cornerRadius(6)
                    }
                }
                .padding(.vertical, 6)

                if !playlist.tracks.isEmpty {
                    Button {
                        if let first = playlist.tracks.first {
                            playerManager.play(
                                track: first,
                                in: playlist.tracks,
                                accountStore: accountStore
                            )
                        }
                    } label: {
                        Label("播放全部（\(playlist.tracks.count) 首）", systemImage: "play.fill")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(playlist.platform.brandColor)
                }
            }

            Section("歌曲列表") {
                if playlist.tracks.isEmpty {
                    Text("暂无歌曲。如为本地歌单，请前往「我的」导入音频；如为在线平台，请先绑定账号与接口。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(playlist.tracks) { track in
                        Button {
                            playerManager.play(
                                track: track,
                                in: playlist.tracks,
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
        .navigationTitle(playlist.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
