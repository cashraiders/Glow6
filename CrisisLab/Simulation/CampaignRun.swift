import Foundation

struct CLDriver: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let summary: String
    let impact: Double

    var impactLabel: String { CLMetric.growth.formatChange(impact) }

    var direction: String {
        if impact > 0.045 { return "Supports growth" }
        if impact < -0.045 { return "Weighs on growth" }
        return "Limited impact"
    }
}

struct CLQuarterReport: Codable, Equatable, Identifiable {
    let snapshot: CLSnapshot
    let previous: CLSnapshot
    let policy: CLPolicy
    let drivers: [CLDriver]
    let shock: CLShock?

    var id: Int { snapshot.quarter }

    var headline: String {
        switch (previous.growth, snapshot.growth) {
        case (_, ..<0) where previous.growth >= 0:
            return "Output turns negative"
        case (..<0, 0...):
            return "Growth returns"
        case (_, ..<0) where snapshot.growth > previous.growth:
            return "The contraction eases"
        case (_, ..<0):
            return "The economy contracts"
        default:
            if snapshot.inflation >= 5 && change(.inflation) > 0.15 { return "Price pressure builds" }
            if change(.growth) >= 0.4 { return "Growth accelerates" }
            if change(.growth) <= -0.4 { return "Growth slows" }
            if change(.unemployment) <= -0.21 { return "Hiring gains momentum" }
            if change(.currency) < -2 { return "The currency weakens" }
            return "Steady economic activity"
        }
    }

    var summary: String {
        let pace = CLMetric.growth.format(snapshot.growth)
        let developments = largestMoves(limit: 3)
            .filter { $0 != .growth && abs(change($0)) >= 0.05 }
            .prefix(2)
            .map { metric in
                let movement = change(metric) > 0 ? "rose" : "fell"
                return "\(metric.name) \(movement) to \(metric.format(snapshot[metric]))."
            }
        return (["Annualized growth reached \(pace)."] + developments).joined(separator: " ")
    }

    func change(_ metric: CLMetric) -> Double {
        snapshot.change(in: metric, since: previous)
    }

    func improved(_ metric: CLMetric) -> Bool {
        metric.isImprovement(from: previous[metric], to: snapshot[metric])
    }

    func largestMoves(limit: Int = 3) -> [CLMetric] {
        let metrics: [CLMetric] = [.growth, .inflation, .unemployment, .currency, .wellbeing, .debt, .budget, .trade]
        let ranked = metrics.sorted { weightedChange($0) > weightedChange($1) }
        return Array(ranked.prefix(max(0, limit)))
    }

    private func weightedChange(_ metric: CLMetric) -> Double {
        let weight: Double
        switch metric {
        case .unemployment: weight = 1.65
        case .currency, .wellbeing, .debt: weight = 0.43
        default: weight = 1
        }
        return abs(change(metric)) * weight
    }
}

struct CLForecastComparison: Equatable {
    let baseline: [CLSnapshot]
    let proposal: [CLSnapshot]

    var horizon: Int { min(baseline.count, proposal.count) }

    func difference(for metric: CLMetric) -> Double {
        guard let reference = baseline.last, let projected = proposal.last else { return 0 }
        return projected[metric] - reference[metric]
    }

    func improved(_ metric: CLMetric) -> Bool {
        guard let reference = baseline.last, let projected = proposal.last else { return false }
        return metric.isImprovement(from: reference[metric], to: projected[metric])
    }

}

struct CLRun: Codable, Identifiable, Equatable {
    let id: UUID
    let scenario: CLScenario
    let opening: CLSnapshot
    private(set) var policy: CLPolicy
    private(set) var reports: [CLQuarterReport]
    private(set) var activeShock: CLShock?

    init(scenario: CLScenario = .openEconomy) {
        id = UUID()
        self.scenario = scenario
        opening = scenario.openingSnapshot()
        policy = scenario.startingPolicy
        reports = []
        activeShock = scenario.beginShock()
    }

    var snapshots: [CLSnapshot] { [opening] + reports.map(\.snapshot) }
    var current: CLSnapshot { reports.last?.snapshot ?? opening }
    var previous: CLSnapshot? { reports.last?.previous }
    var isComplete: Bool { current.quarter >= scenario.duration }

    var objectiveProgress: [CLObjectiveProgress] {
        let evaluation = snapshot(at: min(current.quarter, scenario.duration)) ?? current
        return scenario.objectives.map { $0.evaluate(evaluation, relativeTo: opening) }
    }

    var objectivesMet: Int {
        objectiveProgress.filter(\.isMet).count
    }

    var isSuccessful: Bool {
        isComplete && objectiveProgress.allSatisfy(\.isMet)
    }

    var consecutiveContractionQuarters: Int {
        snapshots.reversed().prefix { $0.growth < 0 && $0.quarter > 0 }.count
    }

    var isRecession: Bool {
        consecutiveContractionQuarters >= 2
    }

    func snapshot(at quarter: Int) -> CLSnapshot? {
        if quarter == 0 { return opening }
        guard quarter > 0, reports.indices.contains(quarter - 1) else { return nil }
        return reports[quarter - 1].snapshot
    }

    func report(for quarter: Int) -> CLQuarterReport? {
        guard quarter > 0, reports.indices.contains(quarter - 1) else { return nil }
        return reports[quarter - 1]
    }

    func recentSnapshots(_ count: Int) -> [CLSnapshot] {
        let available = max(0, count)
        var recent = reports.suffix(available).map(\.snapshot)
        if recent.count < available {
            recent.insert(opening, at: 0)
        }
        return recent
    }

    mutating func trigger(_ scenario: CLScenario) {
        activeShock = scenario.beginShock()
    }

    @discardableResult
    mutating func advance(with policy: CLPolicy) -> CLQuarterReport {
        let report = CLEconomicEngine.advance(from: current, policy: policy, shock: activeShock)
        self.policy = report.policy
        reports.append(report)
        activeShock = activeShock?.forNextQuarter()
        return report
    }

    func forecast(with policy: CLPolicy, quarters: Int = 4) -> [CLSnapshot] {
        let horizon = min(max(0, quarters), 24)
        var snapshots: [CLSnapshot] = []
        snapshots.reserveCapacity(horizon)
        var estimate = current
        var shock = activeShock
        for _ in 0..<horizon {
            estimate = CLEconomicEngine.advance(from: estimate, policy: policy, shock: shock).snapshot
            snapshots.append(estimate)
            shock = shock?.forNextQuarter()
        }
        return snapshots
    }

    func compare(with policy: CLPolicy, quarters: Int = 4) -> CLForecastComparison {
        CLForecastComparison(
            baseline: forecast(with: self.policy, quarters: quarters),
            proposal: forecast(with: policy, quarters: quarters)
        )
    }

    func csv() -> String {
        CLCampaignExport(run: self).csv()
    }
}

struct CLCampaignExport {
    let run: CLRun

    func csv() -> String {
        let opening = row(for: run.opening, policy: run.scenario.startingPolicy, shock: run.scenario.beginShock())
        return ([header(), opening] + run.reports.map { report in
            row(for: report.snapshot, policy: report.policy, shock: report.shock)
        }).joined(separator: "\r\n") + "\r\n"
    }

    private func header() -> String {
        let fields = ["Quarter", "Period", "Campaign", "Shock", "Shock quarters remaining", "Stability score"]
        let measures = CLMetric.allCases.map { "\($0.name) (\($0.unit))" }
        let policies = CLPolicyKey.allCases.map { "Policy: \($0.name) (%)" }
        return encode(fields + measures + policies)
    }

    private func row(for snapshot: CLSnapshot, policy: CLPolicy, shock: CLShock?) -> String {
        let fields = [
            String(snapshot.quarter), snapshot.period, run.scenario.name, shock?.scenario.name ?? "",
            shock.map { String($0.remaining) } ?? "", String(snapshot.score)
        ]
        let measures = CLMetric.allCases.map { CLNumber.decimal(snapshot[$0], digits: 4) }
        let policies = CLPolicyKey.allCases.map { CLNumber.decimal(policy[$0], digits: 2) }
        return encode(fields + measures + policies)
    }

    private func encode(_ fields: [String]) -> String {
        fields.map(quoteIfNeeded).joined(separator: ",")
    }

    private func quoteIfNeeded(_ field: String) -> String {
        guard field.contains(where: { ",\"\r\n".contains($0) || $0.isNewline }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
