import SwiftUI

struct MiniPlayerBar: View {
    let onTap: () -> Void

    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var accountStore: AccountStore

    var body: some View {
        HStack(spacing: 12) {
            // Artwork / Platform Icon
            RoundedRectangle(cornerRadius: 8)
                .fill((playerManager.currentTrack?.platform.brandColor ?? Color.accentColor).gradient)
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: playerManager.currentTrack?.platform.iconName ?? "music.note")
                        .foregroundColor(.white)
                }

            // Track Info
            VStack(alignment: .leading, spacing: 2) {
                Text(playerManager.currentTrack?.title ?? "暂未播放歌曲")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                Text(subtitleText)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Play / Pause & Next controls
            Button {
                playerManager.togglePlayPause()
            } label: {
                Image(systemName: playerManager.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundColor(.primary)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)

            Button {
                playerManager.playNext(accountStore: accountStore)
            } label: {
                Image(systemName: "forward.fill")
                    .font(.body)
                    .foregroundColor(.primary)
                    .frame(width: 32, height: 36)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .overlay(alignment: .top) {
            Divider()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
    }

    private var subtitleText: String {
        guard let track = playerManager.currentTrack else {
            return "在首页选择歌单或搜索歌曲开始播放"
        }
        return "\(track.artist) · \(track.platform.displayName)"
    }
}
