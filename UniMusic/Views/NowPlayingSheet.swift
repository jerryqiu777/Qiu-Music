import SwiftUI

struct NowPlayingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var accountStore: AccountStore

    @State private var isDraggingSlider = false
    @State private var sliderValue: TimeInterval = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer(minLength: 8)

                // Large Cover
                RoundedRectangle(cornerRadius: 24)
                    .fill((playerManager.currentTrack?.platform.brandColor ?? .accentColor).gradient)
                    .frame(width: 260, height: 260)
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
                    .overlay {
                        Image(systemName: playerManager.currentTrack?.platform.iconName ?? "music.note")
                            .font(.system(size: 76))
                            .foregroundColor(.white.opacity(0.92))
                    }

                // Title & Favorite
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(playerManager.currentTrack?.title ?? "暂未播放")
                            .font(.title3)
                            .fontWeight(.bold)
                            .lineLimit(1)
                        Text(playerManager.currentTrack.map { "\($0.artist) · \($0.platform.fullName)" } ?? "请选择一首歌曲")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    if let track = playerManager.currentTrack {
                        Button {
                            accountStore.toggleFavorite(track)
                        } label: {
                            Image(systemName: accountStore.isFavorite(track) ? "heart.fill" : "heart")
                                .font(.title2)
                                .foregroundColor(accountStore.isFavorite(track) ? .red : .secondary)
                        }
                    }
                }
                .padding(.horizontal, 24)

                // Optional notice when track has no live stream URL
                if let notice = playerManager.statusNotice {
                    Text(notice)
                        .font(.caption)
                        .foregroundColor(.orange)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                // Progress Slider
                VStack(spacing: 6) {
                    Slider(
                        value: Binding(
                            get: { isDraggingSlider ? sliderValue : playerManager.currentTime },
                            set: { sliderValue = $0 }
                        ),
                        in: 0...max(playerManager.duration, 1),
                        onEditingChanged: { editing in
                            isDraggingSlider = editing
                            if !editing {
                                playerManager.seek(to: sliderValue)
                            }
                        }
                    )
                    HStack {
                        Text(formatTime(isDraggingSlider ? sliderValue : playerManager.currentTime))
                        Spacer()
                        Text(formatTime(playerManager.duration))
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
                .padding(.horizontal, 24)

                // Transport Controls
                HStack(spacing: 34) {
                    Button {
                        playerManager.cyclePlaybackMode()
                    } label: {
                        Image(systemName: playerManager.playbackMode.iconName)
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }

                    Button {
                        playerManager.playPrevious(accountStore: accountStore)
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.title)
                            .foregroundColor(.primary)
                    }

                    Button {
                        playerManager.togglePlayPause()
                    } label: {
                        Image(systemName: playerManager.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.accentColor)
                    }

                    Button {
                        playerManager.playNext(accountStore: accountStore)
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.title)
                            .foregroundColor(.primary)
                    }

                    Text(playerManager.playbackMode.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .frame(width: 52)
                }

                Spacer()
            }
            .navigationTitle("正在播放")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("收起") { dismiss() }
                }
            }
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
