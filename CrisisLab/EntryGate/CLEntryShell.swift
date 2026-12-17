import Foundation
import SwiftUI

@MainActor
public struct DraftGateShell<Content: View, Loader: View>: View {
    private let loader: Loader
    private let content: Content
    @StateObject private var routePilot: DraftRoutePilot

    public init(
        loader: Loader,
        backendURL: URL? = nil,
        privacyPolicyURL: URL? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.loader = loader
        self.content = content()
        _routePilot = StateObject(wrappedValue: DraftRoutePilot(configuration: DraftGateConfiguration(
            backendURL: backendURL,
            privacyPolicyURL: privacyPolicyURL
        )))
    }

    public var body: some View {
        ZStack {
            switch routePilot.activeSurface {
            case .nativeLab:
                content
            case .remoteBrowse(let url):
                EmbeddedBrowsePane(url: url.absoluteString)
            case .bootHold:
                loader
            }
        }
        .task { await routePilot.resolveRemoteFlowSurface() }
    }
}
