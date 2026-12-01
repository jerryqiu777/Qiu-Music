import SwiftUI
import MusicKit
import WebKit

struct PlatformLoginSheet: View {
    let platform: MusicPlatform

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var localMusicManager: LocalMusicManager
    @EnvironmentObject private var aggregator: MusicAggregatorService

    @State private var username: String = ""
    @State private var apiBaseURL: String = ""
    @State private var authToken: String = ""
    @State private var clientID: String = ""
    @State private var statusMessage: String?
    @State private var isAuthenticating: Bool = false
    @State private var webRequest: WebPlayerRequest?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(platform.brandColor.gradient)
                            .frame(width: 48, height: 48)
                            .overlay {
                                Image(systemName: platform.iconName)
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(platform.fullName)
                                .font(.headline)
                            Text(accountStore.account(for: platform).isConnected ? "当前状态：已登录" : "当前状态：未登录")
                                .font(.caption)
                                .foregroundColor(accountStore.account(for: platform).isConnected ? .green : .secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if platform == .appleMusic {
                    Section("Apple Music 官方授权") {
                        Button {
                            Task {
                                let status = await MusicAuthorization.request()
                                if status == .authorized {
                                    var acc = accountStore.account(for: .appleMusic)
                                    acc.isConnected = true
                                    acc.username = "Apple Music 已授权"
                                    accountStore.saveAccount(acc)
                                    statusMessage = "Apple Music 授权成功！"
                                } else {
                                    statusMessage = "授权未通过（状态：\(status)）。免费 Apple ID 自签时系统会限制 MusicKit，可改用下方网页版。"
                                }
                            }
                        } label: {
                            Label("请求 MusicKit 官方授权", systemImage: "applelogo")
                                .fontWeight(.semibold)
                        }

                        if let webURL = platform.officialHomeURL {
                            Button {
                                webRequest = WebPlayerRequest(
                                    platform: .appleMusic,
                                    initialURL: webURL,
                                    title: "Apple Music 网页版"
                                )
                            } label: {
                                Label("在内置网页版登录 Apple Music", systemImage: "safari")
                            }
                        }
                    }
                } else if platform == .spotify {
                    Section {
                        TextField("Spotify Client ID（在开发者后台免费创建）", text: $clientID)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)

                        Button {
                            isAuthenticating = true
                            statusMessage = nil
                            Task {
                                defer { isAuthenticating = false }
                                do {
                                    let res = try await SpotifyAuthManager.shared.loginWithPKCE(clientID: clientID)
                                    var acc = accountStore.account(for: .spotify)
                                    acc.clientID = clientID
                                    acc.authToken = res.accessToken
                                    acc.refreshToken = res.refreshToken
                                    acc.username = res.displayName
                                    acc.isConnected = true
                                    accountStore.saveAccount(acc)
                                    await aggregator.refreshAllRecommendations(
                                        accounts: accountStore,
                                        localTracks: localMusicManager.tracks
                                    )
                                    statusMessage = "Spotify 登录成功：\(res.displayName)"
                                } catch {
                                    statusMessage = error.localizedDescription
                                }
                            }
                        } label: {
                            HStack {
                                Label("一键跳转 Spotify 官方授权登录", systemImage: "person.badge.key.fill")
                                    .fontWeight(.semibold)
                                if isAuthenticating {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(isAuthenticating)
                    } header: {
                        Text("Spotify 一键 OAuth 登录（推荐）")
                    } footer: {
                        Text("在 Spotify Developer Dashboard 添加回调地址：unimusic://spotify-callback，填入 Client ID 后即可一键登录。")
                    }

                    Section("或者：内置网页版 / 手动 Token") {
                        if let webURL = platform.officialHomeURL {
                            Button {
                                webRequest = WebPlayerRequest(
                                    platform: .spotify,
                                    initialURL: webURL,
                                    title: "Spotify 网页版"
                                )
                            } label: {
                                Label("打开 Spotify 官方网页版登录", systemImage: "safari")
                            }
                        }
                        SecureField("手动粘贴 Access Token（可选）", text: $authToken)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                    }
                } else {
                    // 网易云 / QQ音乐 / 酷狗：首选内置官方网页版登录
                    Section {
                        if let webURL = platform.officialHomeURL {
                            Button {
                                webRequest = WebPlayerRequest(
                                    platform: platform,
                                    initialURL: webURL,
                                    title: "登录 \(platform.fullName)"
                                )
                            } label: {
                                Label("打开 \(platform.fullName) 官方网页版登录并听歌", systemImage: "safari.fill")
                                    .fontWeight(.semibold)
                                    .foregroundColor(platform.brandColor)
                            }
                        }
                    } header: {
                        Text("官方网页版登录（推荐，无需搭建服务器）")
                    } footer: {
                        Text("登录状态会自动保存在 App 本地，登录完成后点右上角「已登录」即可。你也可以随时在首页直接搜索并打开该平台官方网页播歌。")
                    }

                    Section("高级（可选）：自建云端/局域网曲库 API") {
                        TextField("账号昵称（显示用）", text: $username)
                        TextField("自建 API 根地址（例如 https://your-api.com）", text: $apiBaseURL)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                        SecureField("Cookie / Token（可选）", text: $authToken)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                    }
                }

                if let msg = statusMessage {
                    Section {
                        Text(msg)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    if platform != .appleMusic {
                        Button("保存配置") {
                            var acc = accountStore.account(for: platform)
                            acc.username = username.isEmpty ? (acc.username.isEmpty ? platform.fullName : acc.username) : username
                            acc.apiBaseURL = apiBaseURL
                            acc.authToken = authToken
                            acc.clientID = clientID
                            if !apiBaseURL.isEmpty || !authToken.isEmpty {
                                acc.isConnected = true
                            }
                            accountStore.saveAccount(acc)
                            Task {
                                await aggregator.refreshAllRecommendations(
                                    accounts: accountStore,
                                    localTracks: localMusicManager.tracks
                                )
                            }
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }

                    if accountStore.account(for: platform).isConnected {
                        Button("退出登录并清除缓存", role: .destructive) {
                            accountStore.disconnect(platform)
                            clearWebCookiesIfNeeded()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("登录 \(platform.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                let existing = accountStore.account(for: platform)
                username = existing.username
                apiBaseURL = existing.apiBaseURL
                authToken = existing.authToken
                clientID = existing.clientID
            }
            .sheet(item: $webRequest) { req in
                PlatformWebPlayerSheet(request: req)
            }
        }
    }

    private func clearWebCookiesIfNeeded() {
        let dataTypes = Set([WKWebsiteDataTypeCookies, WKWebsiteDataTypeLocalStorage])
        WKWebsiteDataStore.default().removeData(ofTypes: dataTypes, modifiedSince: .distantPast) {}
    }
}
