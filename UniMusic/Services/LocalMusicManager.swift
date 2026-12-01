import Foundation
import AVFoundation
import SwiftUI

@MainActor
final class LocalMusicManager: ObservableObject {
    @Published var tracks: [Track] = []
    @Published var lastError: String?

    private let supportedExtensions: Set<String> = ["mp3", "m4a", "flac", "wav", "aac", "aiff", "alac"]

    var musicDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("LocalMusic", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func fileURL(for fileName: String) -> URL {
        musicDirectory.appendingPathComponent(fileName)
    }

    func reloadLocalTracks() {
        Task {
            let loaded = await scanDirectory()
            self.tracks = loaded
        }
    }

    func importFiles(urls: [URL]) async {
        lastError = nil
        for sourceURL in urls {
            let accessed = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if accessed { sourceURL.stopAccessingSecurityScopedResource() }
            }

            let fileName = sourceURL.lastPathComponent
            let destination = musicDirectory.appendingPathComponent(fileName)
            do {
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: sourceURL, to: destination)
            } catch {
                lastError = "导入失败：\(fileName) (\(error.localizedDescription))"
            }
        }
        let loaded = await scanDirectory()
        self.tracks = loaded
    }

    func deleteTrack(_ track: Track) {
        guard let fileName = track.localFileName else { return }
        let url = fileURL(for: fileName)
        try? FileManager.default.removeItem(at: url)
        tracks.removeAll(where: { $0.id == track.id })
    }

    private func scanDirectory() async -> [Track] {
        var result: [Track] = []
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let scanDirs = [musicDirectory, docs]

        var seenPaths = Set<String>()
        for dir in scanDirs {
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }

            for url in files {
                let ext = url.pathExtension.lowercased()
                guard supportedExtensions.contains(ext) else { continue }
                guard !seenPaths.contains(url.path) else { continue }
                seenPaths.insert(url.path)

                let track = await extractMetadata(from: url)
                result.append(track)
            }
        }
        return result.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    private func extractMetadata(from url: URL) async -> Track {
        let asset = AVURLAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "本地音频"
        var album = "本地曲库"
        var durationSeconds: TimeInterval = 0

        if let duration = try? await asset.load(.duration) {
            let secs = CMTimeGetSeconds(duration)
            if secs.isFinite && secs > 0 {
                durationSeconds = secs
            }
        }

        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                guard let key = item.commonKey else { continue }
                if key == .commonKeyTitle, let value = try? await item.load(.stringValue), !value.isEmpty {
                    title = value
                } else if key == .commonKeyArtist, let value = try? await item.load(.stringValue), !value.isEmpty {
                    artist = value
                } else if key == .commonKeyAlbumName, let value = try? await item.load(.stringValue), !value.isEmpty {
                    album = value
                }
            }
        }

        return Track(
            id: "local_\(url.lastPathComponent)",
            title: title,
            artist: artist,
            album: album,
            duration: durationSeconds,
            platform: .local,
            artworkURL: nil,
            streamURL: url,
            localFileName: url.lastPathComponent,
            platformTrackID: url.lastPathComponent
        )
    }
}
