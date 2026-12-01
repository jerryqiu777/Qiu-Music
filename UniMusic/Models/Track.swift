import Foundation

struct Track: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let platform: MusicPlatform
    let artworkURL: URL?
    let streamURL: URL?
    let localFileName: String?
    let platformTrackID: String?

    init(
        id: String = UUID().uuidString,
        title: String,
        artist: String,
        album: String = "",
        duration: TimeInterval = 0,
        platform: MusicPlatform,
        artworkURL: URL? = nil,
        streamURL: URL? = nil,
        localFileName: String? = nil,
        platformTrackID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.platform = platform
        self.artworkURL = artworkURL
        self.streamURL = streamURL
        self.localFileName = localFileName
        self.platformTrackID = platformTrackID
    }

    var formattedDuration: String {
        guard duration > 0 else { return "--:--" }
        let totalSeconds = Int(duration)
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
