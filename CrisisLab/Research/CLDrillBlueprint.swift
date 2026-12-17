import Foundation

struct CLDrillBlueprint: Identifiable {
    let scenario: CLScenario
    let lever: CLPolicyKey
    let metric: CLMetric
    let quarters: Int

    var id: String {
        "\(scenario.rawValue)/\(lever.rawValue)/\(metric.rawValue)/\(quarters)"
    }

    var horizon: String {
        quarters == 1 ? "1 quarter" : "\(quarters) quarters"
    }

    var experimentsTitle: String {
        "\(metric.name) · \(horizon)"
    }

    func experiment() -> CLExperiment {
        let run = CLRun(scenario: scenario)
        let range = lever.range
        let span = range.upperBound - range.lowerBound
        let baseline = run.policy[lever]
        let delta = span * 0.19
        let lowValue = leverValue(near: baseline - delta)
        let highValue = leverValue(near: baseline + delta)
        var lowPolicy = run.policy
        var highPolicy = run.policy
        lowPolicy[lever] = lowValue
        highPolicy[lever] = highValue
        let lowResults = run.forecast(with: lowPolicy, quarters: quarters)
        let highResults = run.forecast(with: highPolicy, quarters: quarters)
        return CLExperiment(
            blueprint: self,
            baseline: run.current[metric],
            lowSetting: lowValue,
            highSetting: highValue,
            lowResult: lowResults.last?[metric] ?? run.current[metric],
            highResult: highResults.last?[metric] ?? run.current[metric]
        )
    }

    private func leverValue(near value: Double) -> Double {
        let range = lever.range
        let steps = ((value - range.lowerBound) / lever.step).rounded()
        return min(range.upperBound, max(range.lowerBound, range.lowerBound + steps * lever.step))
    }
}

enum CLExperimentAnswer: String, CaseIterable, Identifiable {
    case lower
    case higher
    case equal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lower: "Lower setting"
        case .higher: "Higher setting"
        case .equal: "About the same"
        }
    }
}

struct CLExperiment {
    let blueprint: CLDrillBlueprint
    let baseline: Double
    let lowSetting: Double
    let highSetting: Double
    let lowResult: Double
    let highResult: Double

    var correct: CLExperimentAnswer {
        let difference = highResult - lowResult
        let threshold = max(abs(lowResult) * 0.001, 0.05)
        if abs(difference) < threshold { return .equal }
        let preferredDirection = blueprint.metric.isIncreaseFavorable ? 1.0 : -1.0
        return difference * preferredDirection > 0 ? .higher : .lower
    }

    var question: String {
        let direction = blueprint.metric.isIncreaseFavorable ? "higher" : "lower"
        return "Which setting produces \(direction) \(blueprint.metric.name.lowercased()) after \(blueprint.horizon)?"
    }

    var resultSummary: String {
        switch correct {
        case .equal:
            "The two outcomes are within the experiment’s tolerance. Try another horizon to see how the response develops."
        case .higher:
            "In this starting economy, keeping \(blueprint.lever.name.lowercased()) at the higher setting produced the requested result."
        case .lower:
            "In this starting economy, keeping \(blueprint.lever.name.lowercased()) at the lower setting produced the requested result."
        }
    }

    func measurement(for answer: CLExperimentAnswer) -> (setting: Double, outcome: Double)? {
        switch answer {
        case .lower: (lowSetting, lowResult)
        case .higher: (highSetting, highResult)
        case .equal: nil
        }
    }
}

enum CLDrillIndex {
    static let count = CLScenario.allCases.count * CLPolicyKey.allCases.count * 15

    static func cases(for scenario: CLScenario, lever: CLPolicyKey) -> [CLDrillBlueprint] {
        switch scenario {
        case .openEconomy: CLOpenEconomyExperiments.cases(for: lever)
        case .recession: CLRecessionExperiments.cases(for: lever)
        case .energyShock: CLEnergyShockExperiments.cases(for: lever)
        case .currencyRun: CLCurrencyRunExperiments.cases(for: lever)
        case .debtCrunch: CLDebtCrunchExperiments.cases(for: lever)
        case .tradeFracture: CLTradeFractureExperiments.cases(for: lever)
        case .demandBoom: CLDemandBoomExperiments.cases(for: lever)
        case .productivitySlump: CLProductivitySlumpExperiments.cases(for: lever)
        }
    }
}
