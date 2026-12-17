import SwiftUI
import UIKit
@preconcurrency import WebKit

@MainActor
struct EmbeddedBrowsePane: UIViewRepresentable {
    let url: String
    private let userAgent = makeBrowseUserAgent()

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: makeConfiguration())
        applyChrome(webView, coordinator: context.coordinator)
        loadIfValid(webView)

        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(EmbeddedBrowsePilot.performPullToRefresh(_:)),
            for: .valueChanged
        )
        refreshControl.tintColor = .black
        webView.scrollView.refreshControl = refreshControl

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    func makeCoordinator() -> EmbeddedBrowsePilot {
        EmbeddedBrowsePilot(self)
    }

    func reloadPage(_ webView: WKWebView) {
        webView.reload()
    }

    private func makeConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = prefs
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        return configuration
    }

    private func applyChrome(_ webView: WKWebView, coordinator: EmbeddedBrowsePilot) {
        webView.navigationDelegate = coordinator
        webView.customUserAgent = userAgent
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.showsHorizontalScrollIndicator = false
    }

    private func loadIfValid(_ webView: WKWebView) {
        guard let url = URL(string: url) else { return }
        webView.load(URLRequest(url: url))
    }
}

@MainActor
final class EmbeddedBrowsePilot: NSObject, WKNavigationDelegate {
    let pane: EmbeddedBrowsePane

    init(_ pane: EmbeddedBrowsePane) {
        self.pane = pane
    }

    @objc func performPullToRefresh(_ sender: UIRefreshControl) {
        if let webView = sender.firstSuperviewMatching(WKWebView.self) {
            pane.reloadPage(webView)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            sender.endRefreshing()
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        if navigationAction.request.url != nil {
            DraftSessionVault.lastBrowseURL = pane.url
        }
        decisionHandler(navigationPolicy(for: navigationAction))
    }

    private func navigationPolicy(for navigationAction: WKNavigationAction) -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url, let scheme = url.scheme else {
            return .allow
        }
        let externalSchemes = ["tel", "mailto", "tg", "phonepe", "paytmmp"]
        if externalSchemes.contains(scheme) {
            UIApplication.shared.open(url)
            return .cancel
        }
        return .allow
    }
}

@MainActor
private func makeBrowseUserAgent() -> String {
    let device = UIDevice.current
    let osVersion = device.systemVersion.replacingOccurrences(of: ".", with: "_")
    return """
    Mozilla/5.0 (\(device.model); CPU \(device.model) OS \(osVersion) like Mac OS X) \
    AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(device.systemVersion) Mobile/15E148 Safari/604.1
    """
}
