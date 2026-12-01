import SwiftUI

@main
struct UniMusicApp: App {
    @StateObject private var accountStore = AccountStore()
    @StateObject private var localMusicManager = LocalMusicManager()
    @StateObject private var playerManager = AudioPlayerManager()
    @StateObject private var aggregator = MusicAggregatorService()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(accountStore)
                .environmentObject(localMusicManager)
                .environmentObject(playerManager)
                .environmentObject(aggregator)
                .task {
                    localMusicManager.reloadLocalTracks()
                    await aggregator.refreshAllRecommendations(
                        accounts: accountStore,
                        localTracks: localMusicManager.tracks
                    )
                }
        }
    }
}
