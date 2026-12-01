import SwiftUI
import WebKit

struct WebPlayerRequest: Identifiable, Hashable {
    let id = UUID()
    let platform: MusicPlatform
    let initialURL: URL
    let title: String
}

struct PlatformWebPlayerSheet: View {
    let request: WebPlayerRequest

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var accountStore: AccountStore
    @StateObject private var webModel = WebViewControllerModel()

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                PersistentMusicWebView(url: request.initialURL, model: webModel)
                    .ignoresSafeArea(edges: .bottom)

                if webModel.isLoading {
                    ProgressView(value: webModel.estimatedProgress)
                        .progressViewStyle(.linear)
                        .tint(request.platform.brandColor)
                }
            }
            .navigationTitle(request.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        webModel.goBack()
                    } label: {
                        Image(systemName: "chevron.backward")
                    }
                    .disabled(!webModel.canGoBack)

                    Button {
                        webModel.reload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }

                    Button("已登录") {
                        var acc = accountStore.account(for: request.platform)
                        acc.isConnected = true
                        acc.webSessionLoggedIn = true
                        if acc.username.isEmpty {
                            acc.username = "官方网页已登录"
                        }
                        accountStore.saveAccount(acc)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

@MainActor
final class WebViewControllerModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var estimatedProgress: Double = 0
    @Published var canGoBack: Bool = false
    weak var webView: WKWebView?

    func goBack() {
        webView?.goBack()
    }

    func reload() {
        webView?.reload()
    }
}

struct PersistentMusicWebView: UIViewRepresentable {
    let url: URL
    @ObservedObject var model: WebViewControllerModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.preferredContentMode = .desktop

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"


        context.coordinator.observe(webView: webView)
        DispatchQueue.main.async {
            model.webView = webView
        }
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let model: WebViewControllerModel
        private var progressObservation: NSKeyValueObservation?

        init(model: WebViewControllerModel) {
            self.model = model
        }

        func observe(webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in
                    self?.model.estimatedProgress = wv.estimatedProgress
                    self?.model.canGoBack = wv.canGoBack
                }
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                model.isLoading = true
                model.canGoBack = webView.canGoBack
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                model.isLoading = false
                model.canGoBack = webView.canGoBack
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                model.isLoading = false
            }
        }
    }
}
