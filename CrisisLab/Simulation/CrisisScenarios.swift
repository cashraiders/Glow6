import Foundation

enum CLScenario: String, CaseIterable, Identifiable, Codable {
    case openEconomy
    case recession
    case energyShock
    case currencyRun
    case debtCrunch
    case tradeFracture
    case demandBoom
    case productivitySlump

    var id: String { rawValue }

    var name: String {
        switch self {
        case .openEconomy: "Open Economy"
        case .recession: "Demand Recession"
        case .energyShock: "Energy Shock"
        case .currencyRun: "Currency Run"
        case .debtCrunch: "Debt Squeeze"
        case .tradeFracture: "Trade Fracture"
        case .demandBoom: "Overheating Boom"
        case .productivitySlump: "Productivity Slump"
        }
    }

    var subtitle: String {
        switch self {
        case .openEconomy: "Manage the competing priorities of a stable country."
        case .recession: "Revive demand as households and employers pull back."
        case .energyShock: "Absorb a surge in input costs and protect household incomes."
        case .currencyRun: "Restore confidence in the currency before reserves drain."
        case .debtCrunch: "Stabilize public debt under mounting financing costs."
        case .tradeFracture: "Reroute trade as foreign markets and suppliers close."
        case .demandBoom: "Cool surging prices without derailing the labor market."
        case .productivitySlump: "Rebuild productive capacity while employment weakens."
        }
    }

    var briefing: String {
        switch self {
        case .openEconomy:
            "You inherit a growing open economy with mild inflation and a small public deficit. Make room for better living standards while maintaining stable prices and healthy public finances."
        case .recession:
            "A sharp drop in confidence has interrupted investment and household spending. Employers are already cutting jobs. Borrowing relief and well-timed fiscal support can cushion the setback, at a cost to public finances."
        case .energyShock:
            "A shortage of imported energy is pushing up factory costs. Retail prices rise before wages can catch up. Extra import access can relieve supply pressure, while demand restraint can contain second-round inflation."
        case .currencyRun:
            "Foreign investors are selling local assets. A weaker currency improves export competitiveness but raises the price of imports. Monetary credibility and an improving external balance can rebuild reserves."
        case .debtCrunch:
            "Creditors have begun asking for larger premiums on public borrowing. Interest consumes more of the budget each quarter. Protect output while closing the deficit and putting the debt ratio on a downward path."
        case .tradeFracture:
            "Restrictions abroad have cut off important markets and components. Adapting domestic production and diversifying export support can preserve jobs as supply routes gradually recover."
        case .demandBoom:
            "A wave of household spending has outrun domestic capacity. Growth and hiring are strong while inflation erodes real income. Relieve supply limits and slow borrowing carefully enough to preserve employment."
        case .productivitySlump:
            "A prolonged investment slowdown has worn down productive capacity. Firms struggle to meet demand without raising prices. Sustained investment and stable credit conditions can rebuild productivity."
        }
    }

    var symbol: String {
        switch self {
        case .openEconomy: "globe.americas"
        case .recession: "chart.line.downtrend.xyaxis"
        case .energyShock: "bolt"
        case .currencyRun: "arrow.triangle.swap"
        case .debtCrunch: "exclamationmark.triangle"
        case .tradeFracture: "shippingbox"
        case .demandBoom: "flame"
        case .productivitySlump: "gearshape.2"
        }
    }

    var difficulty: String {
        switch self {
        case .openEconomy: "Introductory"
        case .recession, .demandBoom: "Moderate"
        case .energyShock, .tradeFracture, .productivitySlump: "Advanced"
        case .currencyRun, .debtCrunch: "Expert"
        }
    }

    var duration: Int {
        switch self {
        case .openEconomy, .recession, .demandBoom: 8
        case .energyShock, .currencyRun, .tradeFracture: 10
        case .debtCrunch, .productivitySlump: 12
        }
    }

    var shockDuration: Int {
        switch self {
        case .openEconomy: 0
        case .recession, .energyShock, .demandBoom: 4
        case .currencyRun, .tradeFracture: 5
        case .debtCrunch, .productivitySlump: 6
        }
    }

    var startingPolicy: CLPolicy {
        switch self {
        case .openEconomy: .baseline
        case .recession: .init(rate: 4.5, tax: 24, spending: 25.5)
        case .energyShock: .init(rate: 5.5, tax: 24, spending: 26.5, imports: 94)
        case .currencyRun: .init(rate: 7, tax: 24, spending: 25.5, imports: 95)
        case .debtCrunch: .init(rate: 6, tax: 25.5, spending: 32)
        case .tradeFracture: .init(rate: 5, tax: 24, spending: 26, imports: 93, exports: 90)
        case .demandBoom: .init(rate: 3, tax: 24, spending: 27)
        case .productivitySlump: .init(rate: 5, tax: 25, spending: 26.5, production: 93)
        }
    }

    var effectNotes: [String] {
        switch self {
        case .openEconomy: ["Stable demand", "Moderate public debt", "Flexible trade flows"]
        case .recession: ["Falling consumption", "Higher unemployment", "Weaker price pressure"]
        case .energyShock: ["Costlier production inputs", "Faster inflation", "Rising import bill"]
        case .currencyRun: ["Rapid depreciation", "Shrinking FX reserves", "Imported inflation"]
        case .debtCrunch: ["Higher interest costs", "Weaker business confidence", "Growing fiscal pressure"]
        case .tradeFracture: ["Reduced export sales", "Supply chain bottlenecks", "Weak external balance"]
        case .demandBoom: ["Stronger short-term growth", "Capacity pressure", "Faster inflation"]
        case .productivitySlump: ["Lower potential output", "Weak employment", "Persistent cost pressure"]
        }
    }

    var objectives: [CLObjective] {
        switch self {
        case .openEconomy:
            [.minimum(.wellbeing, 72), .range(.inflation, 1...4), .maximum(.debt, 70)]
        case .recession:
            [.minimum(.growth, 2), .maximum(.unemployment, 6), .minimum(.confidence, 64)]
        case .energyShock:
            [.maximum(.inflation, 3.2), .minimum(.growth, 2.8), .minimum(.wellbeing, 72)]
        case .currencyRun:
            [.minimum(.currency, 86), .minimum(.reserves, 8), .maximum(.inflation, 5)]
        case .debtCrunch:
            [.maximum(.debt, 108), .minimum(.budget, -2.5), .maximum(.unemployment, 8.5)]
        case .tradeFracture:
            [.minimum(.trade, -1), .minimum(.reserves, 9.5), .minimum(.growth, 1.7)]
        case .demandBoom:
            [.range(.inflation, 1...3.5), .maximum(.unemployment, 6), .minimum(.wellbeing, 67)]
        case .productivitySlump:
            [.minimum(.productivity, 96), .minimum(.growth, 2.2), .maximum(.unemployment, 7)]
        }
    }

    func openingSnapshot() -> CLSnapshot {
        var opening = CLSnapshot.opening
        switch self {
        case .openEconomy:
            break
        case .recession:
            opening.growth = -2.2
            opening.unemployment = 7.3
            opening.inflation = 1.6
            opening.wellbeing = 62
            opening.confidence = 46
        case .energyShock:
            opening.growth = 0.6
            opening.inflation = 6.7
            opening.wellbeing = 64
            opening.trade = -2.4
        case .currencyRun:
            opening.currency = 81
            opening.reserves = 8.5
            opening.inflation = 6.4
            opening.confidence = 49
        case .debtCrunch:
            opening.growth = 0.6
            opening.debt = 108
            opening.budget = -9.1
            opening.unemployment = 6.5
            opening.confidence = 51
        case .tradeFracture:
            opening.growth = -0.5
            opening.trade = -4
            opening.currency = 92
            opening.reserves = 12.5
            opening.unemployment = 6.5
        case .demandBoom:
            opening.growth = 5.2
            opening.inflation = 7.2
            opening.unemployment = 4.1
            opening.confidence = 73
        case .productivitySlump:
            opening.growth = -0.8
            opening.productivity = 88
            opening.inflation = 4.3
            opening.unemployment = 6.7
            opening.confidence = 52
        }
        opening.score = CLEconomicEngine.score(opening)
        return opening
    }

    func beginShock() -> CLShock? {
        guard shockDuration > 0 else { return nil }
        return CLShock(scenario: self, remaining: shockDuration, duration: shockDuration)
    }

    func shockProfile() -> CLShockProfile {
        switch self {
        case .openEconomy:
            .init()
        case .recession:
            .init(demand: -5.2, prices: -0.8, external: -0.4, confidence: -14)
        case .energyShock:
            .init(demand: -1.5, supply: -2.6, prices: 6.8, external: -2.3, confidence: -7)
        case .currencyRun:
            .init(demand: -1.4, prices: 2.9, external: -0.8, exchange: -8.5, confidence: -17, reserveFlow: -1.5)
        case .debtCrunch:
            .init(demand: -1.8, exchange: -1.4, confidence: -11, financing: 3.8)
        case .tradeFracture:
            .init(demand: -1.4, supply: -2.8, prices: 2.2, external: -4.4, confidence: -8, reserveFlow: -0.4)
        case .demandBoom:
            .init(demand: 3.3, prices: 2.6, external: -1.2, confidence: 12)
        case .productivitySlump:
            .init(demand: -0.7, supply: -3.1, prices: 2.1, confidence: -8, productivityFlow: -0.42)
        }
    }
}

enum CLPreset: String, CaseIterable, Identifiable, Codable {
    case balanced
    case stimulus
    case austerity
    case disinflation
    case exportDrive
    case selfReliance

    var id: String { rawValue }

    var name: String {
        switch self {
        case .balanced: "Balanced"
        case .stimulus: "Growth Stimulus"
        case .austerity: "Fiscal Repair"
        case .disinflation: "Price Stability"
        case .exportDrive: "Export Drive"
        case .selfReliance: "Domestic Capacity"
        }
    }

    var summary: String {
        switch self {
        case .balanced: "Restore the neutral policy mix."
        case .stimulus: "Ease rates and expand public spending."
        case .austerity: "Raise revenue and narrow the deficit."
        case .disinflation: "Tighten credit and improve access to imports."
        case .exportDrive: "Expand production and favor foreign sales."
        case .selfReliance: "Build local capacity and reduce import dependence."
        }
    }

    var symbol: String {
        switch self {
        case .balanced: "scale.3d"
        case .stimulus: "sparkle"
        case .austerity: "building.columns"
        case .disinflation: "snowflake"
        case .exportDrive: "arrow.up.right"
        case .selfReliance: "gearshape.2"
        }
    }

    var policy: CLPolicy {
        switch self {
        case .balanced: .baseline
        case .stimulus: .init(rate: 2.5, tax: 22.5, spending: 29, production: 107, imports: 103)
        case .austerity: .init(rate: 4.5, tax: 28, spending: 23, production: 102)
        case .disinflation: .init(rate: 8.5, tax: 25, spending: 24.5, production: 108, imports: 112)
        case .exportDrive: .init(rate: 4.5, tax: 25, spending: 26, production: 116, imports: 107, exports: 125)
        case .selfReliance: .init(rate: 5.5, tax: 26, spending: 27, production: 122, imports: 84, exports: 104)
        }
    }
}

struct CLShock: Codable, Equatable {
    let scenario: CLScenario
    var remaining: Int
    let duration: Int

    var intensity: Double {
        guard remaining > 0, duration > 0 else { return 0 }
        return CLNumber.bounded(pow(Double(remaining) / Double(duration), 0.72), 0...1)
    }

    func forNextQuarter() -> Self? {
        guard remaining > 1 else { return nil }
        return Self(scenario: scenario, remaining: remaining - 1, duration: duration)
    }

    func effects() -> CLShockProfile {
        scenario.shockProfile().scaled(to: intensity)
    }
}

struct CLShockProfile {
    var demand: Double = 0
    var supply: Double = 0
    var prices: Double = 0
    var external: Double = 0
    var exchange: Double = 0
    var confidence: Double = 0
    var financing: Double = 0
    var reserveFlow: Double = 0
    var productivityFlow: Double = 0

    func scaled(to intensity: Double) -> Self {
        Self(
            demand: demand * intensity, supply: supply * intensity, prices: prices * intensity,
            external: external * intensity, exchange: exchange * intensity, confidence: confidence * intensity,
            financing: financing * intensity, reserveFlow: reserveFlow * intensity,
            productivityFlow: productivityFlow * intensity
        )
    }
}

struct CLObjective: Identifiable, Equatable {
    enum Comparison: Equatable {
        case atLeast
        case atMost
        case inside(lower: Double)
    }

    let metric: CLMetric
    let target: Double
    let comparison: Comparison

    var id: String { metric.rawValue }
    var name: String { metric.name }

    var summary: String {
        switch comparison {
        case .atLeast: "Reach \(targetLabel) or higher."
        case .atMost: "Keep it at \(targetLabel) or lower."
        case .inside: "Keep it in the \(targetLabel) range."
        }
    }

    var targetLabel: String {
        switch comparison {
        case .atLeast, .atMost: metric.format(target)
        case .inside(let lower): "\(metric.format(lower)) to \(metric.format(target))"
        }
    }

    static func minimum(_ metric: CLMetric, _ target: Double) -> Self {
        Self(metric: metric, target: target, comparison: .atLeast)
    }

    static func maximum(_ metric: CLMetric, _ target: Double) -> Self {
        Self(metric: metric, target: target, comparison: .atMost)
    }

    static func range(_ metric: CLMetric, _ target: ClosedRange<Double>) -> Self {
        Self(metric: metric, target: target.upperBound, comparison: .inside(lower: target.lowerBound))
    }

    func evaluate(_ actual: Double) -> Bool {
        gap(for: actual) == 0
    }

    func gap(for actual: Double) -> Double {
        switch comparison {
        case .atLeast: max(0, target - actual)
        case .atMost: max(0, actual - target)
        case .inside(let lower): max(0, lower - actual, actual - target)
        }
    }

    func evaluate(_ current: CLSnapshot, relativeTo opening: CLSnapshot) -> CLObjectiveProgress {
        let actual = current[metric]
        let currentGap = gap(for: actual)
        let openingGap = gap(for: opening[metric])
        let progress = currentGap == 0 ? 1 : 1 - currentGap / max(openingGap, abs(target) * 0.12, 1)
        return CLObjectiveProgress(
            objective: self, actual: actual, isMet: evaluate(actual),
            progress: CLNumber.bounded(progress, 0...1)
        )
    }
}

struct CLObjectiveProgress: Identifiable, Equatable {
    let objective: CLObjective
    let actual: Double
    let isMet: Bool
    let progress: Double

    var id: String { objective.id }
}
