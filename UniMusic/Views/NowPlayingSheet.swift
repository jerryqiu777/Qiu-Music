import SwiftUI

struct NowPlayingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var playerManager: AudioPlayerManager
    @EnvironmentObject private var accountStore: AccountStore

    @State private var isDraggingSlider = false
    @State private var sliderValue: TimeInterval = 0
    @State private var webRequest: WebPlayerRequest?

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer(minLength: 8)

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill((playerManager.currentTrack?.platform.brandColor ?? .accentColor).gradient)
                    .frame(width: 256, height: 256)
                    .shadow(color: (playerManager.currentTrack?.platform.brandColor ?? .accentColor).opacity(0.35), radius: 22, y: 12)
                    .overlay {
                        Image(systemName: playerManager.currentTrack?.platform.iconName ?? "music.note")
                            .font(.system(size: 76))
                            .foregroundColor(.white.opacity(0.92))
                    }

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
                                .padding(10)
                                .liquidGlassCapsule(interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)

                if let notice = playerManager.statusNotice {
                    VStack(spacing: 8) {
                        Text(notice)
                            .font(.caption)
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.center)
                        if let track = playerManager.currentTrack,
                           let webURL = track.platform.officialSearchURL(query: track.title) {
                            Button {
                                webRequest = WebPlayerRequest(
                                    platform: track.platform,
                                    initialURL: webURL,
                                    title: track.title
                                )
                            } label: {
                                Label("在 \(track.platform.displayName) 官方网页版播放", systemImage: "safari.fill")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .liquidGlassCapsule(interactive: true, tint: track.platform.brandColor)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                }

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

                HStack(spacing: 28) {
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
                            .font(.title2)
                            .foregroundColor(.primary)
                            .padding(12)
                            .liquidGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)

                    Button {
                        playerManager.togglePlayPause()
                    } label: {
                        Image(systemName: playerManager.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(Color.accentColor.gradient))
                            .shadow(color: Color.accentColor.opacity(0.35), radius: 12, y: 6)
                    }
                    .buttonStyle(.plain)

                    Button {
                        playerManager.playNext(accountStore: accountStore)
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.title2)
                            .foregroundColor(.primary)
                            .padding(12)
                            .liquidGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)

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
            .sheet(item: $webRequest) { req in
                PlatformWebPlayerSheet(request: req)
            }
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
