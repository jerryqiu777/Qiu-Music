import Foundation
import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

enum PlaybackMode: String, CaseIterable {
    case sequence = "顺序播放"
    case shuffle = "随机播放"
    case repeatOne = "单曲循环"

    var iconName: String {
        switch self {
        case .sequence: return "repeat"
        case .shuffle: return "shuffle"
        case .repeatOne: return "repeat.1"
        }
    }

    mutating func next() {
        switch self {
        case .sequence: self = .shuffle
        case .shuffle: self = .repeatOne
        case .repeatOne: self = .sequence
        }
    }
}

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published var currentTrack: Track?
    @Published var queue: [Track] = []
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var playbackMode: PlaybackMode = .sequence
    @Published var statusNotice: String?

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?

    init() {
        configureAudioSession()
        configureRemoteCommands()
    }

    func play(track: Track, in list: [Track]? = nil, accountStore: AccountStore? = nil) {
        if let list = list, !list.isEmpty {
            queue = list
        } else if !queue.contains(where: { $0.id == track.id }) {
            queue.insert(track, at: 0)
        }

        currentTrack = track
        accountStore?.recordPlay(track)
        statusNotice = nil

        guard let url = track.streamURL else {
            stopCurrentAVPlayer()
            isPlaying = false
            currentTime = 0
            duration = track.duration
            statusNotice = "当前为示例或未授权曲目，请先在「我的」中配置 \(track.platform.fullName) 账号/接口，或播放本地曲库歌曲。"
            updateNowPlayingInfo()
            return
        }

        startAVPlayer(with: url, fallbackDuration: track.duration)
    }

    func togglePlayPause() {
        guard let player = player else {
            if let track = currentTrack, track.streamURL == nil {
                statusNotice = "请先在「我的」配置 \(track.platform.fullName) 接口或导入本地音频文件。"
            }
            return
        }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlayingInfo()
    }

    func seek(to seconds: TimeInterval) {
        guard let player = player else { return }
        let target = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: target)
        currentTime = seconds
        updateNowPlayingInfo()
    }

    func playNext(accountStore: AccountStore? = nil) {
        guard !queue.isEmpty else { return }
        if playbackMode == .repeatOne, let current = currentTrack {
            play(track: current, in: queue, accountStore: accountStore)
            return
        }
        if playbackMode == .shuffle {
            if let randomTrack = queue.randomElement() {
                play(track: randomTrack, in: queue, accountStore: accountStore)
            }
            return
        }
        if let current = currentTrack,
           let idx = queue.firstIndex(where: { $0.id == current.id }) {
            let nextIdx = (idx + 1) % queue.count
            play(track: queue[nextIdx], in: queue, accountStore: accountStore)
        } else if let first = queue.first {
            play(track: first, in: queue, accountStore: accountStore)
        }
    }

    func playPrevious(accountStore: AccountStore? = nil) {
        guard !queue.isEmpty else { return }
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        if let current = currentTrack,
           let idx = queue.firstIndex(where: { $0.id == current.id }) {
            let prevIdx = (idx - 1 + queue.count) % queue.count
            play(track: queue[prevIdx], in: queue, accountStore: accountStore)
        } else if let first = queue.first {
            play(track: first, in: queue, accountStore: accountStore)
        }
    }

    func cyclePlaybackMode() {
        playbackMode.next()
    }

    private func startAVPlayer(with url: URL, fallbackDuration: TimeInterval) {
        stopCurrentAVPlayer()

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        self.player = newPlayer
        self.duration = fallbackDuration
        self.currentTime = 0

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self = self else { return }
                let secs = CMTimeGetSeconds(time)
                if secs.isFinite {
                    self.currentTime = secs
                }
                if let itemDur = self.player?.currentItem?.duration {
                    let durSecs = CMTimeGetSeconds(itemDur)
                    if durSecs.isFinite && durSecs > 0 {
                        self.duration = durSecs
                    }
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.playNext()
            }
        }

        newPlayer.play()
        isPlaying = true
        updateNowPlayingInfo()
    }

    private func stopCurrentAVPlayer() {
        if let observer = timeObserver, let player = player {
            player.removeTimeObserver(observer)
        }
        timeObserver = nil
        if let endObserver = endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = nil
        player?.pause()
        player = nil
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            print("AudioSession setup failed: \(error)")
        }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if self?.isPlaying == false {
                    self?.togglePlayPause()
                }
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if self?.isPlaying == true {
                    self?.togglePlayPause()
                }
            }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.playNext()
            }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.playPrevious()
            }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in
                self?.seek(to: posEvent.positionTime)
            }
            return .success
        }
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: "\(track.artist) · \(track.platform.displayName)",
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: duration > 0 ? duration : track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let icon = UIImage(systemName: "music.note") {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: icon.size) { _ in icon }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
