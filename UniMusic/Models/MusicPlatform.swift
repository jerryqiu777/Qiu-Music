import SwiftUI

enum MusicPlatform: String, CaseIterable, Identifiable, Codable, Hashable {
    case netease
    case qq
    case kugou
    case appleMusic
    case spotify
    case local

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .netease: return "网易云"
        case .qq: return "QQ音乐"
        case .kugou: return "酷狗"
        case .appleMusic: return "Apple Music"
        case .spotify: return "Spotify"
        case .local: return "本地"
        }
    }

    var fullName: String {
        switch self {
        case .netease: return "网易云音乐"
        case .qq: return "QQ音乐"
        case .kugou: return "酷狗音乐"
        case .appleMusic: return "Apple Music"
        case .spotify: return "Spotify"
        case .local: return "本地音乐"
        }
    }

    var iconName: String {
        switch self {
        case .netease: return "dot.radiowaves.left.and.right"
        case .qq: return "music.note.house.fill"
        case .kugou: return "waveform.circle.fill"
        case .appleMusic: return "applelogo"
        case .spotify: return "antenna.radiowaves.left.and.right"
        case .local: return "folder.fill"
        }
    }

    var brandColor: Color {
        switch self {
        case .netease: return Color(red: 0.85, green: 0.14, blue: 0.17)
        case .qq: return Color(red: 0.11, green: 0.72, blue: 0.42)
        case .kugou: return Color(red: 0.08, green: 0.49, blue: 0.96)
        case .appleMusic: return Color(red: 0.96, green: 0.23, blue: 0.36)
        case .spotify: return Color(red: 0.11, green: 0.73, blue: 0.33)
        case .local: return Color(red: 0.45, green: 0.42, blue: 0.92)
        }
    }

    var supportsEmbeddedWebPlayer: Bool {
        switch self {
        case .netease, .qq, .kugou:
            return true
        case .appleMusic, .spotify, .local:
            return false
        }
    }

    var officialHomeURL: URL? {
        switch self {
        case .netease:
            return URL(string: "https://music.163.com/")
        case .qq:
            return URL(string: "https://y.qq.com/")
        case .kugou:
            return URL(string: "https://www.kugou.com/")
        case .spotify:
            return URL(string: "https://open.spotify.com/")
        case .appleMusic:
            return URL(string: "https://music.apple.com/")
        case .local:
            return nil
        }
    }

    func officialSearchURL(query: String) -> URL? {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        switch self {
        case .netease:
            return URL(string: "https://music.163.com/#/search?s=\(encoded)")
        case .qq:
            return URL(string: "https://y.qq.com/n/ryqq/search?w=\(encoded)")
        case .kugou:
            return URL(string: "https://www.kugou.com/search/index?keyword=\(encoded)")
        case .spotify:
            return URL(string: "https://open.spotify.com/search/\(encoded)")
        case .appleMusic:
            return URL(string: "https://music.apple.com/search?term=\(encoded)")
        case .local:
            return nil
        }
    }
}

enum SearchPlatformFilter: Hashable, Identifiable {
    case all
    case platform(MusicPlatform)

    var id: String {
        switch self {
        case .all: return "all"
        case .platform(let p): return p.rawValue
        }
    }

    var title: String {
        switch self {
        case .all: return "全部平台"
        case .platform(let p): return p.displayName
        }
    }

    static var allOptions: [SearchPlatformFilter] {
        [.all] + MusicPlatform.allCases.map { .platform($0) }
    }
}
