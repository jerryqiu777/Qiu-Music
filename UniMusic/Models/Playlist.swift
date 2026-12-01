import Foundation

struct Playlist: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let platform: MusicPlatform
    let coverURL: URL?
    let tracks: [Track]

    init(
        id: String = UUID().uuidString,
        title: String,
        subtitle: String,
        platform: MusicPlatform,
        coverURL: URL? = nil,
        tracks: [Track] = []
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.platform = platform
        self.coverURL = coverURL
        self.tracks = tracks
    }
}
