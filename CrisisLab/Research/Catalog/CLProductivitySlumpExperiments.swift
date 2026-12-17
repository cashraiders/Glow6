enum CLProductivitySlumpExperiments {
    private static let scenario = CLScenario.productivitySlump

    static func cases(for lever: CLPolicyKey) -> [CLDrillBlueprint] {
        switch lever {
        case .rate:
            [
                rateInflationAt1(), rateGrowthAt1(), rateCurrencyAt1(),
                rateInflationAt2(), rateGrowthAt2(), rateCurrencyAt2(),
                rateInflationAt4(), rateGrowthAt4(), rateCurrencyAt4(),
                rateInflationAt8(), rateGrowthAt8(), rateCurrencyAt8(),
                rateInflationAt12(), rateGrowthAt12(), rateCurrencyAt12()
            ]
        case .tax:
            [
                taxBudgetAt1(), taxUnemploymentAt1(), taxWellbeingAt1(),
                taxBudgetAt2(), taxUnemploymentAt2(), taxWellbeingAt2(),
                taxBudgetAt4(), taxUnemploymentAt4(), taxWellbeingAt4(),
                taxBudgetAt8(), taxUnemploymentAt8(), taxWellbeingAt8(),
                taxBudgetAt12(), taxUnemploymentAt12(), taxWellbeingAt12()
            ]
        case .spending:
            [
                spendingGrowthAt1(), spendingDebtAt1(), spendingWellbeingAt1(),
                spendingGrowthAt2(), spendingDebtAt2(), spendingWellbeingAt2(),
                spendingGrowthAt4(), spendingDebtAt4(), spendingWellbeingAt4(),
                spendingGrowthAt8(), spendingDebtAt8(), spendingWellbeingAt8(),
                spendingGrowthAt12(), spendingDebtAt12(), spendingWellbeingAt12()
            ]
        case .production:
            [
                productionProductivityAt1(), productionGrowthAt1(), productionUnemploymentAt1(),
                productionProductivityAt2(), productionGrowthAt2(), productionUnemploymentAt2(),
                productionProductivityAt4(), productionGrowthAt4(), productionUnemploymentAt4(),
                productionProductivityAt8(), productionGrowthAt8(), productionUnemploymentAt8(),
                productionProductivityAt12(), productionGrowthAt12(), productionUnemploymentAt12()
            ]
        case .imports:
            [
                importsInflationAt1(), importsTradeAt1(), importsReservesAt1(),
                importsInflationAt2(), importsTradeAt2(), importsReservesAt2(),
                importsInflationAt4(), importsTradeAt4(), importsReservesAt4(),
                importsInflationAt8(), importsTradeAt8(), importsReservesAt8(),
                importsInflationAt12(), importsTradeAt12(), importsReservesAt12()
            ]
        case .exports:
            [
                exportsTradeAt1(), exportsCurrencyAt1(), exportsGrowthAt1(),
                exportsTradeAt2(), exportsCurrencyAt2(), exportsGrowthAt2(),
                exportsTradeAt4(), exportsCurrencyAt4(), exportsGrowthAt4(),
                exportsTradeAt8(), exportsCurrencyAt8(), exportsGrowthAt8(),
                exportsTradeAt12(), exportsCurrencyAt12(), exportsGrowthAt12()
            ]
        }
    }

    private static func rateInflationAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .inflation, quarters: 1)
    }

    private static func rateGrowthAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .growth, quarters: 1)
    }

    private static func rateCurrencyAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .currency, quarters: 1)
    }

    private static func rateInflationAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .inflation, quarters: 2)
    }

    private static func rateGrowthAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .growth, quarters: 2)
    }

    private static func rateCurrencyAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .currency, quarters: 2)
    }

    private static func rateInflationAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .inflation, quarters: 4)
    }

    private static func rateGrowthAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .growth, quarters: 4)
    }

    private static func rateCurrencyAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .currency, quarters: 4)
    }

    private static func rateInflationAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .inflation, quarters: 8)
    }

    private static func rateGrowthAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .growth, quarters: 8)
    }

    private static func rateCurrencyAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .currency, quarters: 8)
    }

    private static func rateInflationAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .inflation, quarters: 12)
    }

    private static func rateGrowthAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .growth, quarters: 12)
    }

    private static func rateCurrencyAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .rate, metric: .currency, quarters: 12)
    }

    private static func taxBudgetAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .budget, quarters: 1)
    }

    private static func taxUnemploymentAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .unemployment, quarters: 1)
    }

    private static func taxWellbeingAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .wellbeing, quarters: 1)
    }

    private static func taxBudgetAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .budget, quarters: 2)
    }

    private static func taxUnemploymentAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .unemployment, quarters: 2)
    }

    private static func taxWellbeingAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .wellbeing, quarters: 2)
    }

    private static func taxBudgetAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .budget, quarters: 4)
    }

    private static func taxUnemploymentAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .unemployment, quarters: 4)
    }

    private static func taxWellbeingAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .wellbeing, quarters: 4)
    }

    private static func taxBudgetAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .budget, quarters: 8)
    }

    private static func taxUnemploymentAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .unemployment, quarters: 8)
    }

    private static func taxWellbeingAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .wellbeing, quarters: 8)
    }

    private static func taxBudgetAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .budget, quarters: 12)
    }

    private static func taxUnemploymentAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .unemployment, quarters: 12)
    }

    private static func taxWellbeingAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .tax, metric: .wellbeing, quarters: 12)
    }

    private static func spendingGrowthAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .growth, quarters: 1)
    }

    private static func spendingDebtAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .debt, quarters: 1)
    }

    private static func spendingWellbeingAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .wellbeing, quarters: 1)
    }

    private static func spendingGrowthAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .growth, quarters: 2)
    }

    private static func spendingDebtAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .debt, quarters: 2)
    }

    private static func spendingWellbeingAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .wellbeing, quarters: 2)
    }

    private static func spendingGrowthAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .growth, quarters: 4)
    }

    private static func spendingDebtAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .debt, quarters: 4)
    }

    private static func spendingWellbeingAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .wellbeing, quarters: 4)
    }

    private static func spendingGrowthAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .growth, quarters: 8)
    }

    private static func spendingDebtAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .debt, quarters: 8)
    }

    private static func spendingWellbeingAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .wellbeing, quarters: 8)
    }

    private static func spendingGrowthAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .growth, quarters: 12)
    }

    private static func spendingDebtAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .debt, quarters: 12)
    }

    private static func spendingWellbeingAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .spending, metric: .wellbeing, quarters: 12)
    }

    private static func productionProductivityAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .productivity, quarters: 1)
    }

    private static func productionGrowthAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .growth, quarters: 1)
    }

    private static func productionUnemploymentAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .unemployment, quarters: 1)
    }

    private static func productionProductivityAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .productivity, quarters: 2)
    }

    private static func productionGrowthAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .growth, quarters: 2)
    }

    private static func productionUnemploymentAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .unemployment, quarters: 2)
    }

    private static func productionProductivityAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .productivity, quarters: 4)
    }

    private static func productionGrowthAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .growth, quarters: 4)
    }

    private static func productionUnemploymentAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .unemployment, quarters: 4)
    }

    private static func productionProductivityAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .productivity, quarters: 8)
    }

    private static func productionGrowthAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .growth, quarters: 8)
    }

    private static func productionUnemploymentAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .unemployment, quarters: 8)
    }

    private static func productionProductivityAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .productivity, quarters: 12)
    }

    private static func productionGrowthAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .growth, quarters: 12)
    }

    private static func productionUnemploymentAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .production, metric: .unemployment, quarters: 12)
    }

    private static func importsInflationAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .inflation, quarters: 1)
    }

    private static func importsTradeAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .trade, quarters: 1)
    }

    private static func importsReservesAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .reserves, quarters: 1)
    }

    private static func importsInflationAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .inflation, quarters: 2)
    }

    private static func importsTradeAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .trade, quarters: 2)
    }

    private static func importsReservesAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .reserves, quarters: 2)
    }

    private static func importsInflationAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .inflation, quarters: 4)
    }

    private static func importsTradeAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .trade, quarters: 4)
    }

    private static func importsReservesAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .reserves, quarters: 4)
    }

    private static func importsInflationAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .inflation, quarters: 8)
    }

    private static func importsTradeAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .trade, quarters: 8)
    }

    private static func importsReservesAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .reserves, quarters: 8)
    }

    private static func importsInflationAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .inflation, quarters: 12)
    }

    private static func importsTradeAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .trade, quarters: 12)
    }

    private static func importsReservesAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .imports, metric: .reserves, quarters: 12)
    }

    private static func exportsTradeAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .trade, quarters: 1)
    }

    private static func exportsCurrencyAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .currency, quarters: 1)
    }

    private static func exportsGrowthAt1() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .growth, quarters: 1)
    }

    private static func exportsTradeAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .trade, quarters: 2)
    }

    private static func exportsCurrencyAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .currency, quarters: 2)
    }

    private static func exportsGrowthAt2() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .growth, quarters: 2)
    }

    private static func exportsTradeAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .trade, quarters: 4)
    }

    private static func exportsCurrencyAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .currency, quarters: 4)
    }

    private static func exportsGrowthAt4() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .growth, quarters: 4)
    }

    private static func exportsTradeAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .trade, quarters: 8)
    }

    private static func exportsCurrencyAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .currency, quarters: 8)
    }

    private static func exportsGrowthAt8() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .growth, quarters: 8)
    }

    private static func exportsTradeAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .trade, quarters: 12)
    }

    private static func exportsCurrencyAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .currency, quarters: 12)
    }

    private static func exportsGrowthAt12() -> CLDrillBlueprint {
        CLDrillBlueprint(scenario: scenario, lever: .exports, metric: .growth, quarters: 12)
    }
}
