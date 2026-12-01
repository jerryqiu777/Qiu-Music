import SwiftUI
import MusicKit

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

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 12)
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
                            Text(accountStore.account(for: platform).isConnected ? "当前状态：已连接" : "当前状态：未登录")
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
                                    statusMessage = "授权未通过（状态：\(status)）。注意：使用免费 Apple ID 自签时，系统可能限制 MusicKit 权限。"
                                }
                            }
                        } label: {
                            Label("请求 Apple Music 授权", systemImage: "applelogo")
                                .fontWeight(.semibold)
                        }
                    }
                } else if platform == .spotify {
                    Section("Spotify Web API 配置") {
                        TextField("昵称（可选）", text: $username)
                        TextField("Spotify Client ID（可选）", text: $clientID)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                        SecureField("OAuth Access Token", text: $authToken)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                    }
                } else {
                    Section("自建聚合接口与账号凭证") {
                        TextField("账号昵称（显示用）", text: $username)
                        TextField("API 服务地址（例如 https://your-api.com）", text: $apiBaseURL)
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
                        Button("保存并连接") {
                            var acc = accountStore.account(for: platform)
                            acc.username = username.isEmpty ? platform.fullName : username
                            acc.apiBaseURL = apiBaseURL
                            acc.authToken = authToken
                            acc.clientID = clientID
                            acc.isConnected = true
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
                        Button("退出登录", role: .destructive) {
                            accountStore.disconnect(platform)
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
        }
    }
}
