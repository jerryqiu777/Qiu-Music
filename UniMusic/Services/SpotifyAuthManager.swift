import Foundation
import AuthenticationServices
import CryptoKit
import Security
import UIKit

@MainActor
final class SpotifyAuthManager: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = SpotifyAuthManager()
    private let redirectURI = "unimusic://spotify-callback"
    private let callbackScheme = "unimusic"

    struct TokenResult: Decodable {
        let access_token: String
        let refresh_token: String?
        let expires_in: Int?
    }

    struct UserProfile: Decodable {
        let display_name: String?
        let id: String
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let window = scenes.flatMap(\.windows).first(where: { $0.isKeyWindow }) {
            return window
        }
        return ASPresentationAnchor()
    }

    func loginWithPKCE(clientID: String) async throws -> (accessToken: String, refreshToken: String, displayName: String) {
        let cleanClientID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanClientID.isEmpty else {
            throw NSError(domain: "SpotifyAuth", code: -1, userInfo: [NSLocalizedDescriptionKey: "请先输入 Spotify Client ID"])
        }

        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(from: verifier)

        var authComponents = URLComponents(string: "https://accounts.spotify.com/authorize")!
        authComponents.queryItems = [
            URLQueryItem(name: "client_id", value: cleanClientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: "user-read-private user-library-read playlist-read-private")
        ]

        guard let authURL = authComponents.url else {
            throw NSError(domain: "SpotifyAuth", code: -2, userInfo: [NSLocalizedDescriptionKey: "无法生成 Spotify 授权链接"])
        }

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: callbackScheme
            ) { url, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let url = url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: NSError(
                        domain: "SpotifyAuth",
                        code: -3,
                        userInfo: [NSLocalizedDescriptionKey: "未收到 Spotify 授权回调"]
                    ))
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }

        guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            throw NSError(domain: "SpotifyAuth", code: -4, userInfo: [NSLocalizedDescriptionKey: "授权未返回 code，请重试"])
        }

        let token = try await exchangeCode(code: code, verifier: verifier, clientID: cleanClientID)
        let name = await fetchDisplayName(accessToken: token.access_token) ?? "Spotify 用户"
        return (token.access_token, token.refresh_token ?? "", name)
    }

    private func exchangeCode(code: String, verifier: String, clientID: String) async throws -> TokenResult {
        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var bodyComponents = URLComponents()
        bodyComponents.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_verifier", value: verifier)
        ]
        req.httpBody = bodyComponents.percentEncodedQuery?.data(using: .utf8)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "SpotifyAuth", code: -5, userInfo: [NSLocalizedDescriptionKey: "换取 Token 失败，请检查 Client ID 与 Redirect URI（unimusic://spotify-callback）"])
        }
        return try JSONDecoder().decode(TokenResult.self, from: data)
    }

    private func fetchDisplayName(accessToken: String) async -> String? {
        guard let url = URL(string: "https://api.spotify.com/v1/me") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let profile = try? JSONDecoder().decode(UserProfile.self, from: data) else {
            return nil
        }
        return profile.display_name ?? profile.id
    }

    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
