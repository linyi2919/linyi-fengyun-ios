import SwiftUI
import UIKit
import WebKit

// 紅金武俠風配色
enum Theme {
    static let deepRed = Color(red: 0.43, green: 0.06, blue: 0.06)   // #6E1010
    static let darkRed = Color(red: 0.23, green: 0.03, blue: 0.03)
    static let gold = Color(red: 0.83, green: 0.69, blue: 0.22)      // #D4AF37
    static let cream = Color(red: 0.98, green: 0.95, blue: 0.88)
    static let creamDim = Color(red: 0.85, green: 0.80, blue: 0.70)
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("首頁", systemImage: "house.fill") }
            ArticlesView()
                .tabItem { Label("文章", systemImage: "doc.text.fill") }
        }
        .tint(Theme.gold)
    }
}

// MARK: - 首頁

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var videos: [Video] = []
    @Published var isLoading = false
    @Published var loadFailed = false

    func load() async {
        if isLoading { return }
        isLoading = true
        loadFailed = false
        do {
            videos = try await VideoService.fetchLatestVideos()
            loadFailed = videos.isEmpty
        } catch {
            videos = []
            loadFailed = true
        }
        isLoading = false
    }
}

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.deepRed, Theme.darkRed],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    header
                    introCard
                    subscribeButtons
                    videosSection
                }
                .padding(16)
            }
            .refreshable { await viewModel.load() }
        }
        .task { await viewModel.load() }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(height: 110)
                .accessibilityLabel("林逸風雲台徽")
            Text("林逸風雲")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.gold)
            Text("@linyi_portfolio")
                .font(.subheadline)
                .foregroundStyle(Theme.creamDim)
        }
        .padding(.top, 8)
    }

    private var introCard: some View {
        Text("以年輕視角探討香港文化、廣東歌、歷史人物與當代科技，"
             + "包括《今夜不設防》跨代嘉賓對談。")
            .font(.body)
            .foregroundStyle(Theme.cream)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color.black.opacity(0.25))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.gold.opacity(0.6), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var subscribeButtons: some View {
        HStack(spacing: 12) {
            Button {
                if let url = URL(string: "https://youtube.com/@linyi_portfolio?sub_confirmation=1") {
                    openURL(url)
                }
            } label: {
                Label("訂閱頻道", systemImage: "play.rectangle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .background(Theme.gold)
            .foregroundStyle(Theme.darkRed)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Button {
                if let url = URL(string: "https://youtube.com/@linyi_portfolio") {
                    openURL(url)
                }
            } label: {
                Text("去頻道")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .background(Color.black.opacity(0.25))
            .foregroundStyle(Theme.gold)
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.gold.opacity(0.6), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var videosSection: some View {
        HStack {
            Text("最新影片")
                .font(.title3.bold())
                .foregroundStyle(Theme.gold)
            Spacer()
            Button {
                Task { await viewModel.load() }
            } label: {
                Label("重新整理", systemImage: "arrow.clockwise")
                    .font(.subheadline)
            }
            .foregroundStyle(Theme.cream)
            .disabled(viewModel.isLoading)
        }

        if viewModel.isLoading && viewModel.videos.isEmpty {
            VStack(spacing: 10) {
                ProgressView().tint(Theme.gold)
                Text("載入緊最新影片…")
                    .foregroundStyle(Theme.creamDim)
            }
            .padding(.vertical, 32)
        } else if viewModel.loadFailed {
            VStack(spacing: 10) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.largeTitle)
                    .foregroundStyle(Theme.gold)
                Text("暫時載入唔到最新影片，請檢查網絡後再試。")
                    .foregroundStyle(Theme.cream)
                    .multilineTextAlignment(.center)
                Button("再試一次") { Task { await viewModel.load() } }
                    .font(.headline)
                    .foregroundStyle(Theme.gold)
            }
            .padding(.vertical, 32)
        } else {
            ForEach(viewModel.videos) { video in
                Button { openVideo(video) } label: { videoCard(video) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func videoCard(_ video: Video) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            AsyncImage(url: video.thumbnailURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    ZStack {
                        Theme.deepRed
                        Image(systemName: "play.circle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(Theme.gold)
                    }
                }
            }
            .frame(height: 190)
            .frame(maxWidth: .infinity)
            .clipped()

            Text(video.title)
                .font(.headline)
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.top, 10)

            if !video.published.isEmpty {
                Text(video.published)
                    .font(.subheadline)
                    .foregroundStyle(Theme.creamDim)
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
            }
            Spacer().frame(height: 12)
        }
        .background(Color.black.opacity(0.25))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .stroke(Theme.gold.opacity(0.4), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func openVideo(_ video: Video) {
        // 有 YouTube App 就開 App，冇就開瀏覽器
        if let appURL = URL(string: "youtube://watch?v=\(video.id)"),
           UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = video.watchURL {
            openURL(webURL)
        }
    }
}

// MARK: - 文章（作品集網站應用版）

struct ArticlesView: View {
    @State private var isLoading = true
    @State private var loadFailed = false
    @State private var reloadToken = 0

    var body: some View {
        ZStack {
            Theme.darkRed.ignoresSafeArea()
            WebView(urlString: "https://sites.google.com/view/linyi-portfolio/",
                    isLoading: $isLoading,
                    loadFailed: $loadFailed,
                    reloadToken: reloadToken)
            if isLoading && !loadFailed {
                ProgressView().tint(Theme.gold)
            }
            if loadFailed {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.largeTitle)
                        .foregroundStyle(Theme.gold)
                    Text("文章頁暫時載入唔到，請檢查網絡後再試。")
                        .foregroundStyle(Theme.cream)
                        .multilineTextAlignment(.center)
                    Button("重新載入") {
                        loadFailed = false
                        isLoading = true
                        reloadToken += 1
                    }
                    .font(.headline)
                    .foregroundStyle(Theme.gold)
                }
                .padding(24)
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    let urlString: String
    @Binding var isLoading: Bool
    @Binding var loadFailed: Bool
    let reloadToken: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, loadFailed: $loadFailed)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        if let url = URL(string: urlString) {
            webView.load(URLRequest(url: url))
        }
        context.coordinator.lastReloadToken = reloadToken
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            if let url = URL(string: urlString) {
                webView.load(URLRequest(url: url))
            }
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isLoading: Bool
        @Binding var loadFailed: Bool
        var lastReloadToken = 0

        init(isLoading: Binding<Bool>, loadFailed: Binding<Bool>) {
            _isLoading = isLoading
            _loadFailed = loadFailed
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading = false
            loadFailed = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            loadFailed = true
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            // 用戶撳返回/取消載入唔當失敗
            if (error as NSError).code == NSURLErrorCancelled { return }
            isLoading = false
            loadFailed = true
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // 網站入面嘅 YouTube 連結開 YouTube App/瀏覽器，其餘留喺 App 內
            if let url = navigationAction.request.url,
               let host = url.host?.lowercased(),
               host == "youtube.com" || host == "www.youtube.com" || host == "youtu.be" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
