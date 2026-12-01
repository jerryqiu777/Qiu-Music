import Foundation

struct PlatformAccount: Codable, Hashable {
    var platform: MusicPlatform
    var isConnected: Bool = false
    var username: String = ""
    var apiBaseURL: String = ""
    var authToken: String = ""
    var refreshToken: String = ""
    var clientID: String = ""
    var webSessionLoggedIn: Bool = false
    var lastUpdated: Date? = nil
}
