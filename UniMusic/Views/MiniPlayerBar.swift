import SwiftUI

struct MiniPlayerBar: View {
    let onTap: () -> Void

    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var accountStore: AccountStore

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill((playerManager.currentTrack?.platform.brandColor ?? Color.accentColor).gradient)
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: playerManager.currentTrack?.platform.iconName ?? "music.note")
                        .foregroundColor(.white)
                }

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

            Button {
                playerManager.togglePlayPause()
            } label: {
                Image(systemName: playerManager.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundColor(.primary)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)

            Button {
                playerManager.playNext(accountStore: accountStore)
            } label: {
                Image(systemName: "forward.fill")
                    .font(.body)
                    .foregroundColor(.primary)
                    .frame(width: 30, height: 34)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .liquidGlassRoundedRect(cornerRadius: 20, interactive: true)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
    }

    private var subtitleText: String {
        guard let track = playerManager.currentTrack else {
            return "在首页选择歌单、搜索或进入官方网页版听歌"
        }
        return "\(track.artist) · \(track.platform.displayName)"
    }
}
