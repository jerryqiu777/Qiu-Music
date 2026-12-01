import Foundation
import SwiftUI

@MainActor
final class AccountStore: ObservableObject {
    @Published var accounts: [MusicPlatform: PlatformAccount] = [:]
    @Published var favorites: [Track] = []
    @Published var recentlyPlayed: [Track] = []

    private let accountsKey = "unimusic_accounts_v1"
    private let favoritesKey = "unimusic_favorites_v1"
    private let recentKey = "unimusic_recent_v1"

    init() {
        loadAll()
    }

    func account(for platform: MusicPlatform) -> PlatformAccount {
        accounts[platform] ?? PlatformAccount(platform: platform)
    }

    func saveAccount(_ account: PlatformAccount) {
        var updated = account
        updated.lastUpdated = Date()
        accounts[account.platform] = updated
        persistAccounts()
    }

    func disconnect(_ platform: MusicPlatform) {
        accounts[platform] = PlatformAccount(platform: platform)
        persistAccounts()
    }

    func isFavorite(_ track: Track) -> Bool {
        favorites.contains(where: { $0.id == track.id })
    }

    func toggleFavorite(_ track: Track) {
        if let idx = favorites.firstIndex(where: { $0.id == track.id }) {
            favorites.remove(at: idx)
        } else {
            favorites.insert(track, at: 0)
        }
        persistFavorites()
    }

    func recordPlay(_ track: Track) {
        recentlyPlayed.removeAll(where: { $0.id == track.id })
        recentlyPlayed.insert(track, at: 0)
        if recentlyPlayed.count > 50 {
            recentlyPlayed = Array(recentlyPlayed.prefix(50))
        }
        persistRecent()
    }

    private func loadAll() {
        if let data = UserDefaults.standard.data(forKey: accountsKey),
           let decoded = try? JSONDecoder().decode([String: PlatformAccount].self, from: data) {
            var map: [MusicPlatform: PlatformAccount] = [:]
            for (k, v) in decoded {
                if let p = MusicPlatform(rawValue: k) {
                    map[p] = v
                }
            }
            accounts = map
        }

        if let data = UserDefaults.standard.data(forKey: favoritesKey),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) {
            favorites = decoded
        }

        if let data = UserDefaults.standard.data(forKey: recentKey),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) {
            recentlyPlayed = decoded
        }
    }

    private func persistAccounts() {
        var raw: [String: PlatformAccount] = [:]
        for (k, v) in accounts {
            raw[k.rawValue] = v
        }
        if let data = try? JSONEncoder().encode(raw) {
            UserDefaults.standard.set(data, forKey: accountsKey)
        }
    }

    private func persistFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: favoritesKey)
        }
    }

    private func persistRecent() {
        if let data = try? JSONEncoder().encode(recentlyPlayed) {
            UserDefaults.standard.set(data, forKey: recentKey)
        }
    }
}
