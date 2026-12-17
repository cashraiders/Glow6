import Foundation

enum CLEconomicEngine {
    static func advance(from previous: CLSnapshot, policy: CLPolicy, shock: CLShock?) -> CLQuarterReport {
        let inputs = CLQuarterInputs(previous: previous, policy: policy.normalized(), shock: shock)
        let channels = CLTransmission(inputs: inputs)
        let outcome = CLQuarterOutcome(channels: channels)
        var snapshot = outcome.snapshot()
        snapshot.score = score(snapshot)
        return CLQuarterReport(
            snapshot: snapshot, previous: previous, policy: inputs.policy,
            drivers: channels.drivers(), shock: shock
        )
    }

    static func score(_ snapshot: CLSnapshot) -> Int {
        let jobs = max(0, 25 - abs(snapshot.unemployment - 4.5) * 2.4)
        let prices = max(0, 25 - abs(snapshot.inflation - 2) * 2.8)
        let prosperity = snapshot.wellbeing * 0.30
        let publicFinances = max(0, 12 - max(0, snapshot.debt - 55) * 0.14 - max(0, -snapshot.budget - 2) * 0.38)
        let external = CLNumber.bounded(snapshot.reserves * 0.55 - abs(snapshot.currency - 100) * 0.035, 0...8)
        return Int(CLNumber.bounded(jobs + prices + prosperity + publicFinances + external, 0...100).rounded())
    }
}

struct CLQuarterInputs {
    let previous: CLSnapshot
    let policy: CLPolicy
    let shock: CLShock?

    var taxChange: Double { CLPolicyKey.tax.movement(in: policy) }
    var spendingChange: Double { CLPolicyKey.spending.movement(in: policy) }
    var industryChange: Double { CLPolicyKey.production.movement(in: policy) }
    var importChange: Double { CLPolicyKey.imports.movement(in: policy) }
    var exportChange: Double { CLPolicyKey.exports.movement(in: policy) }

    var expectedPrices: Double {
        CLNumber.blended(2, CLNumber.bounded(previous.inflation, -5...18), rate: 0.53)
    }

    var realRate: Double { policy.rate - expectedPrices }

    var costPressureFromDebt: Double {
        max(0, previous.debt - 62) * 0.033
    }

    var externalPressure: Double {
        max(0, 11 - previous.reserves) * 0.26
    }

    var shockEffects: CLShockProfile {
        shock?.effects() ?? CLShockProfile()
    }
}

struct CLTransmission {
    let inputs: CLQuarterInputs

    var previous: CLSnapshot { inputs.previous }
    var effects: CLShockProfile { inputs.shockEffects }

    var monetary: Double {
        CLNumber.bounded((2.35 - inputs.realRate) * 0.48 - inputs.costPressureFromDebt * 0.31, -8.8...3.4)
    }

    var fiscal: Double {
        inputs.spendingChange * 0.37 - inputs.taxChange * 0.25 - max(0, -previous.budget - 5) * 0.10
    }

    var domesticSupply: Double {
        let rampCosts = pow(max(0, inputs.industryChange - 16), 1.24) * 0.025
        return inputs.industryChange * 0.061 + (previous.productivity - 100) * 0.080 - rampCosts
    }

    var householdDemand: Double {
        (previous.confidence - 64) * 0.049
            - max(0, previous.inflation - 3) * 0.12
            - max(0, previous.unemployment - 5.4) * 0.16
    }

    var exportDemand: Double {
        let competitiveness = (100 - previous.currency) * 0.044
        let industrialReadiness = max(-0.75, domesticSupply * 0.26)
        return inputs.exportChange * 0.052 + competitiveness + industrialReadiness
    }

    var importSupply: Double {
        let affordability = (previous.currency - 100) * 0.025
        return CLNumber.bounded(inputs.importChange * 0.055 + affordability, -4.5...3.5)
    }

    var tradeStimulus: Double {
        exportDemand * 0.66 + importSupply * 0.20 + effects.external * 0.28
    }

    var outputPotential: Double {
        CLNumber.bounded(2.2 + domesticSupply + importSupply * 0.70 + effects.supply, -6.5...9)
    }

    var demandPressure: Double {
        monetary + fiscal + householdDemand + exportDemand * 0.42 + effects.demand
    }

    var growthTarget: Double {
        let demand = 2.15 + demandPressure + tradeStimulus + domesticSupply * 0.37 + effects.supply * 0.42
        let pressure = max(0, demand - outputPotential - 1.4) * 0.31
        return demand - pressure
    }

    var outputGap: Double {
        CLNumber.bounded(growthTarget - outputPotential, -12...12)
    }

    var tariffPricePressure: Double {
        -importSupply * 0.32 - (previous.currency - 100) * 0.020
    }

    var borrowingPremium: Double {
        inputs.costPressureFromDebt + max(0, -previous.budget - 3) * 0.11 + effects.financing
    }

    var exportShare: Double {
        CLNumber.bounded(23.5 + exportDemand * 1.45 + effects.external * 0.95, 10...42)
    }

    var importShare: Double {
        let incomeDemand = CLNumber.bounded(demandPressure * 0.22, -2.4...2.6)
        let localSubstitution = max(0, domesticSupply) * 0.32
        let priceOfEnergy = max(0, effects.prices - 2.6) * 0.47
        return CLNumber.bounded(24 + importSupply * 1.25 + incomeDemand - localSubstitution + priceOfEnergy, 11...40)
    }

    func drivers() -> [CLDriver] {
        let shock = effects.demand + effects.supply * 0.42 + effects.external * 0.28
        let flow = tradeStimulus + exportDemand * 0.42 - effects.external * 0.28
        let capacity = domesticSupply * 0.37
        var entries = [
            CLDriver(id: "credit", name: "Credit conditions", summary: "Real interest rates change households’ borrowing and firms’ investment.", impact: monetary),
            CLDriver(id: "fiscal", name: "Fiscal demand", summary: "Public spending raises demand while higher taxes reduce disposable income.", impact: fiscal),
            CLDriver(id: "industry", name: "Domestic capacity", summary: "Production targets and productivity set the pace of local output.", impact: capacity),
            CLDriver(id: "trade", name: "Foreign trade", summary: "Orders from abroad and imported inputs affect production.", impact: flow),
            CLDriver(id: "households", name: "Household demand", summary: "Confidence, job availability and prices shape consumer spending.", impact: householdDemand)
        ]
        if let active = inputs.shock {
            entries.append(CLDriver(id: "shock", name: active.scenario.name, summary: active.scenario.subtitle, impact: shock))
        }
        return entries.sorted { lhs, rhs in
            if abs(lhs.impact) == abs(rhs.impact) {
                return lhs.id < rhs.id
            }
            return abs(lhs.impact) > abs(rhs.impact)
        }
    }
}

struct CLQuarterOutcome {
    let channels: CLTransmission

    var inputs: CLQuarterInputs { channels.inputs }
    var previous: CLSnapshot { inputs.previous }
    var effects: CLShockProfile { inputs.shockEffects }

    func snapshot() -> CLSnapshot {
        let growth = outputGrowth()
        let prices = inflation()
        let jobs = unemployment(at: growth)
        let trade = tradeBalance()
        let exchange = currency(prices: prices, trade: trade)
        let budget = budgetBalance(growth: growth, unemployment: jobs)
        let confidence = confidence(growth: growth, prices: prices, unemployment: jobs, budget: budget)
        let reserves = reserves(trade: trade, confidence: confidence)
        let debt = debtRatio(growth: growth, prices: prices, budget: budget)
        let wellbeing = wellbeing(growth: growth, prices: prices, unemployment: jobs, confidence: confidence)
        let productivity = productivity()
        let gdp = previous.gdp * quarterlyGrowthFactor(from: growth)
        return CLSnapshot(
            quarter: previous.quarter + 1, gdp: gdp, growth: growth, inflation: prices,
            unemployment: jobs, currency: exchange, wellbeing: wellbeing, debt: debt,
            budget: budget, trade: trade, confidence: confidence, productivity: productivity,
            reserves: reserves, score: 0
        )
    }

    func outputGrowth() -> Double {
        CLNumber.bounded(CLNumber.blended(previous.growth, channels.growthTarget, rate: 0.62), -16...14)
    }

    func quarterlyGrowthFactor(from annualizedRate: Double) -> Double {
        pow(1 + annualizedRate / 100, 0.25)
    }

    func inflation() -> Double {
        let demand = channels.outputGap * 0.52
        let wagePressure = max(0, 4.9 - previous.unemployment) * 0.43
        let industryPressure = -channels.domesticSupply * 0.20
        let expansionCost = max(0, inputs.industryChange - 21) * 0.026
        let target = 2 + demand + wagePressure + industryPressure + expansionCost + channels.tariffPricePressure + effects.prices
        return CLNumber.bounded(CLNumber.blended(previous.inflation, target, rate: 0.42), -6...24)
    }

    func unemployment(at growth: Double) -> Double {
        let matching = (previous.unemployment - 5.3) * 0.124
        let hiring = (growth - 2.0) * 0.185
        let jobCreation = max(0, inputs.industryChange) * 0.007
        return CLNumber.bounded(previous.unemployment - hiring - matching - jobCreation, 2.5...30)
    }

    func tradeBalance() -> Double {
        let current = channels.exportShare - channels.importShare
        return CLNumber.bounded(CLNumber.blended(previous.trade, current, rate: 0.64), -22...28)
    }

    func currency(prices: Double, trade: Double) -> Double {
        let rateSupport = (inputs.realRate - 2.35) * 0.52
        let priceDrift = max(0, prices - 2) * 0.36
        let reserveSupport = (previous.reserves - 12) * 0.11
        let meanReversion = (100 - previous.currency) * 0.105
        let flows = rateSupport + trade * 0.29 + reserveSupport + meanReversion - priceDrift
        let debtDrag = inputs.costPressureFromDebt * 0.33
        return CLNumber.bounded(previous.currency + flows - debtDrag - inputs.externalPressure + effects.exchange, 35...155)
    }

    func budgetBalance(growth: Double, unemployment: Double) -> Double {
        let revenueGain = (growth - 2.15) * 0.31
        let collectionLoss = max(0, inputs.policy.tax - 30) * 0.36
        let socialOutlays = max(0, unemployment - 5.4) * 0.34
        let debtService = previous.debt * (max(inputs.policy.rate, 1) * 0.26 + channels.borrowingPremium * 0.70) / 100
        let industryInvestment = max(0, inputs.industryChange) * 0.041
        let exportPrograms = max(0, inputs.exportChange) * 0.018
        let revenue = inputs.policy.tax + revenueGain - collectionLoss
        let outlays = inputs.policy.spending + socialOutlays + debtService + industryInvestment + exportPrograms
        return CLNumber.bounded(revenue - outlays, -40...35)
    }

    func debtRatio(growth: Double, prices: Double, budget: Double) -> Double {
        let nominalFactor = quarterlyGrowthFactor(from: CLNumber.bounded(growth + prices, -22...38))
        return CLNumber.bounded(previous.debt / nominalFactor - budget / 4, 5...245)
    }

    func confidence(growth: Double, prices: Double, unemployment: Double, budget: Double) -> Double {
        let target = 65 + growth * 2.5 - abs(prices - 2) * 1.75 - max(0, unemployment - 4.8) * 2.1
            + min(0, budget + 3) * 0.66 - inputs.costPressureFromDebt * 2 + effects.confidence
        return CLNumber.bounded(CLNumber.blended(previous.confidence, target, rate: 0.34), 5...98)
    }

    func reserves(trade: Double, confidence: Double) -> Double {
        let financingFlows = (confidence - 60) * 0.018 + (inputs.realRate - 2.35) * 0.047
        let controlledInflows = trade * 0.22
        let currencySupport = max(0, 93 - previous.currency) * 0.024
        let neutralReserveManagement = (14.5 - previous.reserves) * 0.039
        let change = financingFlows + controlledInflows + neutralReserveManagement - currencySupport + effects.reserveFlow
        return CLNumber.bounded(previous.reserves + change, 0.7...40)
    }

    func productivity() -> Double {
        let expansion = inputs.industryChange * 0.063
        let fundingEnvironment = (inputs.realRate - 2.35) * -0.040
        let capitalInflows = channels.importSupply * 0.080
        let convergence = (100 - previous.productivity) * 0.085
        return CLNumber.bounded(previous.productivity + expansion + fundingEnvironment + capitalInflows + convergence + effects.productivityFlow, 59...157)
    }

    func wellbeing(growth: Double, prices: Double, unemployment: Double, confidence: Double) -> Double {
        let realIncome = growth * 1.1 - max(0, prices - 2) * 1.1
        let jobs = (unemployment - 5.1) * -1.65
        let services = min(inputs.spendingChange, 13) * 0.33
        let taxBurden = max(0, inputs.taxChange) * 0.27
        let outlook = (confidence - 64) * 0.16
        let target = 70 + realIncome + jobs + services + outlook - taxBurden
        return CLNumber.bounded(CLNumber.blended(previous.wellbeing, target, rate: 0.37), 9...96)
    }
}
