import Foundation
import Observation
import UIKit

enum CLTab: String, CaseIterable, Identifiable {
    case overview
    case policy
    case scenarios
    case reports

    var id: String { rawValue }

    var label: String {
        switch self {
        case .overview: "Overview"
        case .policy: "Policy"
        case .scenarios: "Scenarios"
        case .reports: "Reports"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .policy: "slider.horizontal.3"
        case .scenarios: "bolt"
        case .reports: "doc.text"
        }
    }
}

enum CLSettingsDestination {
    case research
    case tour
}

struct CLResearchProgress: Codable {
    var attempts: [String: Int] = [:]
    var correct: Set<String> = []
}

private struct CLSaveEnvelope: Codable {
    var run = CLRun()
    var draft = CLPolicy.baseline
    var archived: [CLRun] = []
    var training = CLResearchProgress()
    var onboardingDone = false
    var haptics = true
}

private struct CLDeviceJournal {
    private let url: URL

    init(directory: URL? = nil) {
        let root = directory ?? URL.applicationSupportDirectory
        url = root.appending(path: "CrisisLab", directoryHint: .isDirectory)
            .appending(path: "DeskState.json", directoryHint: .notDirectory)
    }

    fileprivate func load() throws -> CLSaveEnvelope? {
        do {
            return try JSONDecoder().decode(CLSaveEnvelope.self, from: Data(contentsOf: url))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    fileprivate func save(_ envelope: CLSaveEnvelope) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(envelope)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}

@MainActor
@Observable
final class CLDesk {
    var tab: CLTab = .overview
    var showSettings = false
    var showResearch = false
    var replayTour = false
    var settingsDestination: CLSettingsDestination?
    private(set) var saveIssue: String?

    private var saved: CLSaveEnvelope
    private let journal: CLDeviceJournal
    let wire: CLWire

    var run: CLRun { saved.run }
    var draft: CLPolicy { saved.draft }
    var archived: [CLRun] { saved.archived }
    var training: CLResearchProgress { saved.training }
    var didOnboard: Bool { saved.onboardingDone }
    var haptics: Bool {
        get { saved.haptics }
        set {
            saved.haptics = newValue
            persist()
            if newValue { tap() }
        }
    }
    var wireStatus: CLWireStatus { wire.status }
    var pulse: CLPulse { wire.pulse }
    var wireAssessment: String? { wire.assessment }

    init(storageDirectory: URL? = nil, wireEndpoint: URL = CLStaticLinks.wire) {
        let journal = CLDeviceJournal(directory: storageDirectory)
        self.journal = journal
        wire = CLWire(endpoint: wireEndpoint)

        do {
            saved = try journal.load() ?? CLSaveEnvelope()
        } catch {
            saved = CLSaveEnvelope()
            saveIssue = "The previous journal could not be opened."
        }
    }

    func select(_ tab: CLTab) {
        guard self.tab != tab else { return }
        self.tab = tab
        tap()
    }

    func setPolicy(_ key: CLPolicyKey, to value: Double) {
        guard value.isFinite else { return }
        let proposed = key.normalized(value)
        guard abs(saved.draft[key] - proposed) > 0.00001 else { return }
        saved.draft[key] = proposed
        persist()
    }

    func apply(_ preset: CLPreset) {
        saved.draft = preset.policy
        persist()
        tap()
    }

    func resetDraft() {
        saved.draft = saved.run.policy
        persist()
        tap()
    }

    func advance() {
        let policy = saved.draft
        let report = saved.run.advance(with: policy)
        saved.draft = saved.run.policy
        persist()
        wire.report(report.snapshot, scenario: saved.run.scenario)
        if haptics { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    }

    func start(_ scenario: CLScenario) {
        if saved.run.current.quarter > 0 {
            saved.archived.insert(saved.run, at: 0)
            saved.archived = Array(saved.archived.prefix(8))
        }
        saved.run = CLRun(scenario: scenario)
        saved.draft = saved.run.policy
        wire.clearAssessment()
        tab = .overview
        persist()
        tap()
    }

    func trigger(_ scenario: CLScenario) {
        saved.run.trigger(scenario)
        persist()
        tab = .overview
        tap()
    }

    func reconnect() {
        wire.reconnect()
        tap()
    }

    func finishTour() {
        guard !saved.onboardingDone else { return }
        saved.onboardingDone = true
        persist()
    }

    func recordAnswer(_ id: String, correct: Bool) {
        saved.training.attempts[id, default: 0] += 1
        if correct { saved.training.correct.insert(id) }
        persist()
        if haptics {
            UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .warning)
        }
    }

    func resetData() {
        saved = CLSaveEnvelope(onboardingDone: true, haptics: saved.haptics)
        wire.clearAssessment()
        tab = .overview
        persist()
        tap()
    }

    func tap() {
        if haptics { UISelectionFeedbackGenerator().selectionChanged() }
    }

    private func persist() {
        do {
            try journal.save(saved)
            saveIssue = nil
        } catch {
            saveIssue = "Changes could not be saved to this device."
        }
    }
}
