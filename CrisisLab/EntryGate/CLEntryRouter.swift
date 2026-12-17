import Combine
import Foundation
import Network

@MainActor
final class DraftRoutePilot: ObservableObject {
    @Published private(set) var activeSurface: DraftSurfacePhase = .bootHold

    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "DraftRoutePilot.NetworkPath")
    private let http = GameDataHTTP()
    private let configuration: DraftGateConfiguration
    private let startupTimeout: TimeInterval = 12
    private var isNetworkUnavailable = false

    init(configuration: DraftGateConfiguration) {
        self.configuration = configuration
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let isUnavailable = path.status == .unsatisfied
            Task { @MainActor [weak self] in
                self?.updateNetworkAvailability(isUnavailable)
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    func resolveRemoteFlowSurface() async {
        guard activeSurface == .bootHold else { return }
        let destination = await fetchConfiguredRemoteBrowseURL(timeout: startupTimeout)
        guard !Task.isCancelled, activeSurface == .bootHold else { return }

        if let destination, !isNetworkUnavailable {
            activeSurface = .remoteBrowse(destination)
        } else {
            activeSurface = .nativeLab
        }
        DraftSessionVault.isFirstLaunch = false
    }

    private func fetchConfiguredRemoteBrowseURL(timeout: TimeInterval) async -> URL? {
        guard let endpoint = configuration.configEndpoint else { return nil }

        do {
            let configData = try await http.get(endpoint, timeout: timeout)
            let configURL = try JSONDecoder().decode(URLConfig.self, from: configData).url
            let response = try await http.getResponse(configURL, timeout: timeout)
            let final = response.url
            guard final != configuration.privacyPolicyURL else { return nil }
            return final
        } catch {
            return nil
        }
    }

    private func updateNetworkAvailability(_ isUnavailable: Bool) {
        isNetworkUnavailable = isUnavailable
        if isUnavailable, case .remoteBrowse = activeSurface {
            activeSurface = .nativeLab
        }
    }

    deinit {
        pathMonitor.cancel()
    }
}
