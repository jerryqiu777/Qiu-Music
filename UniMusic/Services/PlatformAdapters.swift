import Foundation
import MusicKit

// MARK: - Unified JSON response format for user-configured self-hosted API adapters
struct CustomAPIPlaylistDTO: Decodable {
    let id: String?
    let title: String
    let subtitle: String?
    let coverUrl: String?
    let tracks: [CustomAPITrackDTO]?
}

struct CustomAPITrackDTO: Decodable {
    let id: String?
    let title: String
    let artist: String
    let album: String?
    let duration: Double?
    let artworkUrl: String?
    let streamUrl: String?
}

struct CustomAPIPlaylistsEnvelope: Decodable {
    let playlists: [CustomAPIPlaylistDTO]
}

struct CustomAPISearchEnvelope: Decodable {
    let tracks: [CustomAPITrackDTO]
}

// MARK: - Spotify Web API DTOs
struct SpotifySearchResponse: Decodable {
    struct TracksContainer: Decodable {
        let items: [SpotifyTrackItem]
    }
    let tracks: TracksContainer
}

struct SpotifyTrackItem: Decodable {
    struct Artist: Decodable { let name: String }
    struct Album: Decodable {
        struct ImageObj: Decodable { let url: String }
        let name: String
        let images: [ImageObj]
    }
    let id: String
    let name: String
    let duration_ms: Int
    let preview_url: String?
    let artists: [Artist]
    let album: Album
}

struct SpotifyFeaturedResponse: Decodable {
    struct PlaylistsContainer: Decodable {
        let items: [SpotifyPlaylistItem]
    }
    struct SpotifyPlaylistItem: Decodable {
        struct ImageObj: Decodable { let url: String }
        let id: String
        let name: String
        let description: String?
        let images: [ImageObj]?
    }
    let playlists: PlaylistsContainer
}

// MARK: - Adapter Helpers
enum PlatformAdapters {
    // 1. Custom HTTP Adapter (网易云 / QQ音乐 / 酷狗 via user's own API server)
    // Expected endpoints:
    //   GET {baseURL}/recommendations?platform={netease|qq|kugou}
    //   GET {baseURL}/search?platform={netease|qq|kugou}&q={keyword}
    static func fetchCustomRecommendations(
        platform: MusicPlatform,
        account: PlatformAccount
    ) async -> [Playlist]? {
        let trimmed = account.apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard account.isConnected, !trimmed.isEmpty,
              var components = URLComponents(string: trimmed + "/recommendations") else {
            return nil
        }
        components.queryItems = [URLQueryItem(name: "platform", value: platform.rawValue)]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        if !account.authToken.isEmpty {
            request.setValue(account.authToken, forHTTPHeaderField: "Authorization")
            request.setValue(account.authToken, forHTTPHeaderField: "X-Music-Cookie")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(CustomAPIPlaylistsEnvelope.self, from: data)
            return decoded.playlists.map { dto in
                Playlist(
                    id: dto.id ?? UUID().uuidString,
                    title: dto.title,
                    subtitle: dto.subtitle ?? "\(platform.fullName) 推荐",
                    platform: platform,
                    coverURL: dto.coverUrl.flatMap(URL.init(string:)),
                    tracks: (dto.tracks ?? []).map { t in
                        Track(
                            id: t.id ?? UUID().uuidString,
                            title: t.title,
                            artist: t.artist,
                            album: t.album ?? "",
                            duration: t.duration ?? 0,
                            platform: platform,
                            artworkURL: t.artworkUrl.flatMap(URL.init(string:)),
                            streamURL: t.streamUrl.flatMap(URL.init(string:)),
                            platformTrackID: t.id
                        )
                    }
                )
            }
        } catch {
            return nil
        }
    }

    static func searchCustomAPI(
        query: String,
        platform: MusicPlatform,
        account: PlatformAccount
    ) async -> [Track]? {
        let trimmed = account.apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard account.isConnected, !trimmed.isEmpty,
              var components = URLComponents(string: trimmed + "/search") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "platform", value: platform.rawValue),
            URLQueryItem(name: "q", value: query)
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        if !account.authToken.isEmpty {
            request.setValue(account.authToken, forHTTPHeaderField: "Authorization")
            request.setValue(account.authToken, forHTTPHeaderField: "X-Music-Cookie")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(CustomAPISearchEnvelope.self, from: data)
            return decoded.tracks.map { t in
                Track(
                    id: t.id ?? UUID().uuidString,
                    title: t.title,
                    artist: t.artist,
                    album: t.album ?? "",
                    duration: t.duration ?? 0,
                    platform: platform,
                    artworkURL: t.artworkUrl.flatMap(URL.init(string:)),
                    streamURL: t.streamUrl.flatMap(URL.init(string:)),
                    platformTrackID: t.id
                )
            }
        } catch {
            return nil
        }
    }

    // 2. Spotify Web API (Official API with user's OAuth Access Token)
    static func fetchSpotifyRecommendations(account: PlatformAccount) async -> [Playlist]? {
        guard account.isConnected, !account.authToken.isEmpty,
              let url = URL(string: "https://api.spotify.com/v1/browse/featured-playlists?limit=8") else {
            return nil
        }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(account.authToken)", forHTTPHeaderField: "Authorization")
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(SpotifyFeaturedResponse.self, from: data)
            return decoded.playlists.items.map { item in
                Playlist(
                    id: "spotify_pl_\(item.id)",
                    title: item.name,
                    subtitle: item.description ?? "Spotify 精选歌单",
                    platform: .spotify,
                    coverURL: item.images?.first.flatMap { URL(string: $0.url) },
                    tracks: []
                )
            }
        } catch {
            return nil
        }
    }

    static func searchSpotify(query: String, account: PlatformAccount) async -> [Track]? {
        guard account.isConnected, !account.authToken.isEmpty,
              var components = URLComponents(string: "https://api.spotify.com/v1/search") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "type", value: "track"),
            URLQueryItem(name: "limit", value: "15")
        ]
        guard let url = components.url else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(account.authToken)", forHTTPHeaderField: "Authorization")
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(SpotifySearchResponse.self, from: data)
            return decoded.tracks.items.map { item in
                Track(
                    id: "spotify_\(item.id)",
                    title: item.name,
                    artist: item.artists.map(\.name).joined(separator: ", "),
                    album: item.album.name,
                    duration: Double(item.duration_ms) / 1000.0,
                    platform: .spotify,
                    artworkURL: item.album.images.first.flatMap { URL(string: $0.url) },
                    streamURL: item.preview_url.flatMap(URL.init(string:)),
                    platformTrackID: item.id
                )
            }
        } catch {
            return nil
        }
    }

    // 3. Apple Music (Official MusicKit Catalog Search when authorized)
    static func searchAppleMusic(query: String) async -> [Track]? {
        guard MusicAuthorization.currentStatus == .authorized else { return nil }
        do {
            var request = MusicCatalogSearchRequest(term: query, types: [Song.self])
            request.limit = 15
            let response = try await request.response()
            return response.songs.map { song in
                Track(
                    id: "apple_\(song.id.rawValue)",
                    title: song.title,
                    artist: song.artistName,
                    album: song.albumTitle ?? "",
                    duration: song.duration ?? 0,
                    platform: .appleMusic,
                    artworkURL: song.artwork?.url(width: 300, height: 300),
                    streamURL: song.previewAssets?.first?.url,
                    platformTrackID: song.id.rawValue
                )
            }
        } catch {
            return nil
        }
    }
}
