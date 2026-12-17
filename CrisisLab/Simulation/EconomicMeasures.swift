import Foundation

enum CLPolicyKey: String, CaseIterable, Identifiable, Codable {
    case rate
    case tax
    case spending
    case production
    case imports
    case exports

    var id: String { rawValue }

    var name: String {
        switch self {
        case .rate: "Interest rate"
        case .tax: "Tax rate"
        case .spending: "Public spending"
        case .production: "Production target"
        case .imports: "Import access"
        case .exports: "Export support"
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .rate: 0...24
        case .tax: 10...45
        case .spending: 12...48
        case .production: 70...135
        case .imports: 50...150
        case .exports: 50...150
        }
    }

    var step: Double {
        switch self {
        case .rate, .tax, .spending: 0.25
        case .production, .imports, .exports: 1
        }
    }

    var symbol: String {
        switch self {
        case .rate: "percent"
        case .tax: "receipt"
        case .spending: "building.columns"
        case .production: "gearshape.2"
        case .imports: "tray.and.arrow.down"
        case .exports: "tray.and.arrow.up"
        }
    }

    var summary: String {
        switch self {
        case .rate: "Higher rates cool borrowing and prices, while slowing investment and hiring."
        case .tax: "Set the share of national income collected before losses from weaker demand."
        case .spending: "Set public outlays as a share of GDP. Deficit spending adds to public debt."
        case .production: "Direct industry to expand or contract against its baseline capacity."
        case .imports: "Change access to overseas goods. Imports ease bottlenecks and use foreign currency."
        case .exports: "Support foreign sales to lift output and reserves, while using domestic capacity."
        }
    }

    var baseline: Double {
        switch self {
        case .rate: 4.5
        case .tax: 24
        case .spending: 25.5
        case .production, .imports, .exports: 100
        }
    }

    func format(_ value: Double) -> String {
        switch self {
        case .rate, .tax, .spending:
            let digits = (value * 10).rounded() == value * 10 ? 1 : 2
            return "\(CLNumber.decimal(value, digits: digits))%"
        case .production, .imports, .exports:
            return "\(CLNumber.decimal(value, digits: 0))%"
        }
    }

    func normalized(_ value: Double) -> Double {
        guard value.isFinite else { return baseline }
        return CLNumber.bounded((value / step).rounded() * step, range)
    }

    func movement(in policy: CLPolicy) -> Double {
        policy[self] - baseline
    }
}

struct CLPolicy: Codable, Equatable {
    var rate: Double = 4.5
    var tax: Double = 24
    var spending: Double = 25.5
    var production: Double = 100
    var imports: Double = 100
    var exports: Double = 100

    static let baseline = Self()

    subscript(key: CLPolicyKey) -> Double {
        get {
            switch key {
            case .rate: rate
            case .tax: tax
            case .spending: spending
            case .production: production
            case .imports: imports
            case .exports: exports
            }
        }
        set {
            let value = key.normalized(newValue)
            switch key {
            case .rate: rate = value
            case .tax: tax = value
            case .spending: spending = value
            case .production: production = value
            case .imports: imports = value
            case .exports: exports = value
            }
        }
    }

    func normalized() -> Self {
        var policy = Self.baseline
        for key in CLPolicyKey.allCases {
            policy[key] = self[key]
        }
        return policy
    }

    func replacing(_ key: CLPolicyKey, with value: Double) -> Self {
        var copy = self
        copy[key] = value
        return copy
    }

}

enum CLMetric: String, CaseIterable, Identifiable, Codable {
    case gdp
    case growth
    case inflation
    case unemployment
    case currency
    case wellbeing
    case debt
    case budget
    case trade
    case confidence
    case productivity
    case reserves

    var id: String { rawValue }

    var name: String {
        switch self {
        case .gdp: "Real GDP"
        case .growth: "GDP growth"
        case .inflation: "Inflation"
        case .unemployment: "Unemployment"
        case .currency: "Currency"
        case .wellbeing: "Wellbeing"
        case .debt: "Public debt"
        case .budget: "Budget balance"
        case .trade: "Trade balance"
        case .confidence: "Confidence"
        case .productivity: "Productivity"
        case .reserves: "FX reserves"
        }
    }

    var symbol: String {
        switch self {
        case .gdp: "chart.bar.xaxis"
        case .growth: "chart.line.uptrend.xyaxis"
        case .inflation: "flame"
        case .unemployment: "person.2"
        case .currency: "arrow.left.arrow.right"
        case .wellbeing: "heart"
        case .debt: "creditcard"
        case .budget: "building.columns"
        case .trade: "shippingbox"
        case .confidence: "gauge.with.dots.needle.67percent"
        case .productivity: "gearshape.2"
        case .reserves: "banknote"
        }
    }

    var summary: String {
        switch self {
        case .gdp: "The inflation-adjusted value of goods and services produced in the economy."
        case .growth: "The latest real GDP growth rate expressed on an annualized basis."
        case .inflation: "How quickly prices are changing. Stable prices cluster near 2%."
        case .unemployment: "The percentage of the labor force actively seeking work."
        case .currency: "The local currency against a trade-weighted basket, indexed to 100."
        case .wellbeing: "A score out of 100 reflecting jobs, purchasing power, services and household confidence."
        case .debt: "Outstanding public debt as a percentage of annual GDP."
        case .budget: "Annualized public revenue minus expenditure and interest, as a percentage of GDP."
        case .trade: "The value of exports minus imports, as a percentage of GDP."
        case .confidence: "An index of the outlook among firms and households."
        case .productivity: "Output per unit of effort, indexed to 100 at the neutral starting point."
        case .reserves: "Foreign exchange available to absorb a shock, as a percentage of GDP."
        }
    }

    var isIncreaseFavorable: Bool {
        switch self {
        case .inflation, .unemployment, .debt: false
        default: true
        }
    }

    var unit: String {
        switch self {
        case .gdp: "billions"
        case .growth, .inflation, .unemployment, .debt, .budget, .trade, .reserves: "%"
        case .currency, .wellbeing, .confidence, .productivity: "index"
        }
    }

    func format(_ value: Double) -> String {
        switch self {
        case .gdp: CLNumber.output(value)
        case .budget, .trade: CLNumber.signed(value, suffix: "%")
        case .growth, .inflation, .unemployment, .debt, .reserves: "\(CLNumber.decimal(value))%"
        case .currency, .wellbeing, .confidence, .productivity: CLNumber.decimal(value)
        }
    }

    func formatChange(_ value: Double) -> String {
        switch self {
        case .gdp: CLNumber.signed(value, prefix: "$", suffix: "B")
        case .growth, .inflation, .unemployment, .debt, .budget, .trade, .reserves:
            CLNumber.signed(value, suffix: " pp")
        case .currency, .wellbeing, .confidence, .productivity: CLNumber.signed(value, suffix: " pts")
        }
    }

    func isImprovement(from old: Double, to new: Double) -> Bool {
        if self == .inflation {
            return abs(new - 2) < abs(old - 2)
        }
        return isIncreaseFavorable ? new > old : new < old
    }
}

struct CLSnapshot: Codable, Equatable, Identifiable {
    static let opening = Self(
        quarter: 0, gdp: 1_240, growth: 2.4, inflation: 2.7, unemployment: 5.4,
        currency: 100, wellbeing: 68, debt: 63, budget: -2.4, trade: -0.5,
        confidence: 64, productivity: 100, reserves: 14.5, score: 85
    )

    var quarter: Int
    var gdp: Double
    var growth: Double
    var inflation: Double
    var unemployment: Double
    var currency: Double
    var wellbeing: Double
    var debt: Double
    var budget: Double
    var trade: Double
    var confidence: Double
    var productivity: Double
    var reserves: Double
    var score: Int

    var id: Int { quarter }
    var year: Int { quarter == 0 ? 1 : (quarter - 1) / 4 + 1 }
    var quarterOfYear: Int { quarter == 0 ? 0 : (quarter - 1) % 4 + 1 }
    var period: String { quarter == 0 ? "Opening" : "Y\(year) Q\(quarterOfYear)" }

    subscript(metric: CLMetric) -> Double {
        switch metric {
        case .gdp: gdp
        case .growth: growth
        case .inflation: inflation
        case .unemployment: unemployment
        case .currency: currency
        case .wellbeing: wellbeing
        case .debt: debt
        case .budget: budget
        case .trade: trade
        case .confidence: confidence
        case .productivity: productivity
        case .reserves: reserves
        }
    }

    func change(in metric: CLMetric, since earlier: Self) -> Double {
        self[metric] - earlier[metric]
    }
}

enum CLNumber {
    static let locale = Locale(identifier: "en_US_POSIX")

    static func decimal(_ value: Double, digits: Int = 1) -> String {
        let cutoff = pow(10.0, -Double(digits)) / 2
        let displayValue = abs(value) < cutoff ? 0.0 : value
        return String(format: "%.*f", locale: locale, digits, displayValue)
    }

    static func signed(_ value: Double, prefix: String = "", suffix: String = "", digits: Int = 1) -> String {
        let minimum = pow(10.0, -Double(digits)) / 2
        let sign = abs(value) < minimum ? "" : value > 0 ? "+" : "−"
        return "\(sign)\(prefix)\(decimal(abs(value), digits: digits))\(suffix)"
    }

    static func output(_ value: Double) -> String {
        if value >= 1_000 {
            return "$\(decimal(value / 1_000, digits: 2))T"
        }
        return "$\(decimal(value))B"
    }

    static func bounded(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }

    static func blended(_ previous: Double, _ target: Double, rate: Double) -> Double {
        previous + (target - previous) * rate
    }
}
