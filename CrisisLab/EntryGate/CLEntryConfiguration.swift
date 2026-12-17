import Foundation

struct DraftGateConfiguration {
    let backendURL: URL?
    let privacyPolicyURL: URL?

    init(backendURL: URL?, privacyPolicyURL: URL?) {
        self.backendURL = backendURL ?? Self.configuredURL(environmentKey: "DRAFT_BACKEND_URL", bundleKey: "DraftBackendURL")
        self.privacyPolicyURL = privacyPolicyURL ?? Self.configuredURL(
            environmentKey: "DRAFT_GATE_PRIVACY_POLICY_URL",
            bundleKey: "DraftGatePrivacyPolicyURL"
        )
    }

    var configEndpoint: URL? {
        guard let backendURL, GameDataHTTP.isHTTPURL(backendURL),
              backendURL.query == nil, backendURL.fragment == nil else { return nil }
        return backendURL.appendingPathComponent("api").appendingPathComponent("config")
    }

    private static func configuredURL(environmentKey: String, bundleKey: String) -> URL? {
        let values = [
            ProcessInfo.processInfo.environment[environmentKey],
            Bundle.main.object(forInfoDictionaryKey: bundleKey) as? String
        ].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let value = values.first(where: { !$0.isEmpty }), let url = URL(string: value),
              GameDataHTTP.isHTTPURL(url) else { return nil }
        return url
    }
}

struct URLConfig: Decodable {
    let url: URL
}
