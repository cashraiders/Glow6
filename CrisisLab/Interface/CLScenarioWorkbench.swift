import SwiftUI

struct CLScenarioWorkbench: View {
    @Environment(CLDesk.self) private var desk
    @State private var selectedScenario: CLScenario?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top, spacing: 9) {
                    CLPageHeading(
                        section: "Crisis simulator",
                        title: "Scenarios",
                        subtitle: "Run a crisis campaign or apply a shock to the economy you already manage."
                    )
                    CLGlyphButton(symbol: "gearshape", label: "Settings") {
                        desk.showSettings = true
                    }
                }
                currentCampaign(desk.run)
                scenarioLibrary
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 21)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $selectedScenario) { scenario in
            CLScenarioBrief(scenario: scenario)
        }
    }

    private func currentCampaign(_ run: CLRun) -> some View {
        let duration = run.scenario.duration
        let elapsed = run.current.quarter
        return VStack(alignment: .leading, spacing: 10) {
            CLSectionHeading(title: "Active campaign")
            CLPanel(padding: 15) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(run.scenario.name)
                                .font(CLType.display(25))
                                .tracking(-0.74)
                                .foregroundStyle(CLTone.text)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(campaignStatus(run))
                                .font(CLType.body(13))
                                .foregroundStyle(CLTone.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: run.scenario.symbol)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(CLTone.accent)
                            .frame(width: 38, height: 38)
                            .background(CLTone.accent.opacity(0.10), in: .rect(cornerRadius: 6))
                            .accessibilityHidden(true)
                    }
                    if let shock = run.activeShock {
                        CLShockNotice(shock: shock)
                    }
                    CLMeter(progress: Double(elapsed) / Double(max(1, duration)))
                    HStack {
                        CLKicker(text: "Objectives", tint: CLTone.muted)
                        Spacer(minLength: 4)
                        Text("\(run.objectivesMet) / \(run.objectiveProgress.count) met")
                            .font(CLType.mono(10))
                            .foregroundStyle(run.objectivesMet == run.objectiveProgress.count ? CLTone.positive : CLTone.muted)
                    }
                    ForEach(run.objectiveProgress) { entry in
                        CLObjectiveRow(progress: entry)
                    }
                }
            }
        }
    }

    private func campaignStatus(_ run: CLRun) -> String {
        if run.isComplete {
            return run.isSuccessful ? "Horizon reached · objectives met" : "Horizon reached · objectives missed"
        }
        return "\(run.current.quarter) of \(run.scenario.duration) quarters complete"
    }

    private var scenarioLibrary: some View {
        VStack(alignment: .leading, spacing: 10) {
            CLSectionHeading(title: "Scenario library", caption: "\(CLScenario.allCases.count) scenarios")
            Button {
                selectedScenario = .recession
            } label: {
                CLSpotlightScenario(scenario: .recession)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the scenario briefing")
            ForEach(CLScenario.allCases.filter { $0 != .recession }) { scenario in
                Button {
                    selectedScenario = scenario
                } label: {
                    CLScenarioCard(scenario: scenario)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the scenario briefing")
            }
        }
    }
}

private struct CLShockNotice: View {
    let shock: CLShock

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 12, weight: .semibold))
                .accessibilityHidden(true)
            Text(shock.scenario.name)
                .font(CLType.strong(12))
            Spacer(minLength: 4)
            Text(shock.remaining == 1 ? "1 quarter left" : "\(shock.remaining) quarters left")
                .font(CLType.mono(10))
                .multilineTextAlignment(.trailing)
        }
        .foregroundStyle(CLTone.warning)
        .padding(9)
        .background(CLTone.warning.opacity(0.09), in: .rect(cornerRadius: 5))
        .accessibilityElement(children: .combine)
    }
}

private struct CLObjectiveRow: View {
    let progress: CLObjectiveProgress

    var body: some View {
        let tint = progress.isMet ? CLTone.positive : CLTone.muted
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: progress.isMet ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                Text(progress.objective.name)
                    .font(CLType.strong(13))
                    .foregroundStyle(CLTone.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
                Text(progress.objective.metric.format(progress.actual))
                    .font(CLType.mono(11))
                    .foregroundStyle(tint)
            }
            HStack {
                Text(progress.objective.summary)
                    .font(CLType.body(11))
                    .foregroundStyle(CLTone.muted)
                Spacer(minLength: 0)
                if progress.isMet {
                    Text("MET")
                        .font(CLType.mono(9))
                        .foregroundStyle(CLTone.positive)
                }
            }
            .padding(.leading, 19)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CLSpotlightScenario: View {
    let scenario: CLScenario
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let run = CLRun(scenario: scenario)
        let opening = run.current[.growth]
        let trend = [opening] + run.forecast(with: run.policy, quarters: 6).map { $0[.growth] }
        CLPanel(tint: CLTone.accent, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 5) {
                    CLSignalPill(title: scenario.difficulty)
                    Spacer(minLength: 1)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                        .accessibilityHidden(true)
                }
                ZStack(alignment: .bottomTrailing) {
                    if !textSize.isAccessibilitySize {
                        CLMicroPlot(values: trend, tint: CLTone.accent)
                            .frame(width: 110, height: 64)
                            .opacity(0.65)
                            .offset(x: 0, y: 1)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(scenario.name)
                            .font(CLType.display(27))
                            .tracking(-0.82)
                            .foregroundStyle(CLTone.text)
                        Text(scenario.subtitle)
                            .font(CLType.body(13))
                            .foregroundStyle(CLTone.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: textSize.isAccessibilitySize ? .infinity : 220, alignment: .leading)
                        Label("Starting growth \(CLMetric.growth.format(opening))", systemImage: scenario.symbol)
                            .font(CLType.mono(10))
                            .foregroundStyle(CLTone.accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .multilineTextAlignment(.leading)
        }
    }
}

private struct CLScenarioCard: View {
    let scenario: CLScenario

    var body: some View {
        CLPanel(tint: scenario.difficultyTint, padding: 12, radius: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: scenario.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(scenario.difficultyTint)
                    .frame(width: 34, height: 34)
                    .background(scenario.difficultyTint.opacity(0.10), in: .rect(cornerRadius: 6))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(scenario.name)
                        .font(CLType.strong(15))
                        .foregroundStyle(CLTone.text)
                    Text(scenario.subtitle)
                        .font(CLType.body(13))
                        .foregroundStyle(CLTone.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(scenario.difficulty)  ·  \(scenario.duration) quarters")
                        .font(CLType.mono(10))
                        .foregroundStyle(scenario.difficultyTint)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(CLTone.muted)
                    .padding(.top, 3)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct CLScenarioBrief: View {
    let scenario: CLScenario
    @Environment(CLDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss
    @State private var confirmation: CLScenarioDecision?

    var body: some View {
        CLSheetFrame(section: "Scenario briefing", name: scenario.name) {
            HStack(spacing: 7) {
                CLSignalPill(title: scenario.difficulty, tint: scenario.difficultyTint)
                CLSignalPill(title: "\(scenario.duration) quarters")
            }
            Text(scenario.briefing)
                .font(CLType.body(15))
                .foregroundStyle(CLTone.muted)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            CLSectionHeading(title: "Economic conditions")
            CLPanel {
                VStack(alignment: .leading, spacing: 11) {
                    ForEach(scenario.effectNotes, id: \.self) { note in
                        Label(note, systemImage: "waveform.path")
                            .font(CLType.strong(14))
                            .foregroundStyle(CLTone.text)
                    }
                }
            }
            CLSectionHeading(title: "Campaign objectives")
            CLPanel {
                VStack(alignment: .leading, spacing: 13) {
                    ForEach(scenario.objectives) { goal in
                        CLCaptionRow(symbol: goal.metric.symbol, title: goal.name, detail: goal.summary)
                    }
                }
            }
            CLControl(title: "Start campaign", symbol: "arrow.right") {
                if desk.run.current.quarter > 0 || desk.run.activeShock != nil || desk.draft != desk.run.policy {
                    confirmation = .campaign
                } else {
                    execute(.campaign)
                }
            }
            if scenario.shockDuration > 0 {
                CLControl(title: "Apply shock to current run", symbol: "bolt", primary: false) {
                    if desk.run.activeShock != nil {
                        confirmation = .shock
                    } else {
                        execute(.shock)
                    }
                }
                Text("A shock lasts \(scenario.shockDuration) quarters. Your campaign objectives and quarter history carry forward.")
                    .font(CLType.body(13))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .alert(item: $confirmation) { choice in
            Alert(
                title: Text(choice.title),
                message: Text(confirmationText(choice)),
                primaryButton: .destructive(Text(choice.label)) { execute(choice) },
                secondaryButton: .cancel()
            )
        }
    }

    private func confirmationText(_ choice: CLScenarioDecision) -> String {
        switch choice {
        case .campaign:
            if desk.run.current.quarter > 0 {
                return "This opens \(scenario.name) at its first quarter. You can find your current campaign in Reports."
            }
            return "This opens \(scenario.name) at its first quarter with the scenario’s starting policies."
        case .shock:
            return "\(scenario.name) will replace the active shock beginning with your next quarter."
        }
    }

    private func execute(_ choice: CLScenarioDecision) {
        dismiss()
        switch choice {
        case .campaign: desk.start(scenario)
        case .shock: desk.trigger(scenario)
        }
    }
}

private enum CLScenarioDecision: String, Identifiable {
    case campaign
    case shock

    var id: String { rawValue }

    var title: String {
        switch self {
        case .campaign: "Start a new campaign?"
        case .shock: "Replace the active shock?"
        }
    }

    var label: String {
        switch self {
        case .campaign: "Start Campaign"
        case .shock: "Apply Shock"
        }
    }
}

private extension CLScenario {
    var difficultyTint: Color {
        switch self {
        case .openEconomy: CLTone.positive
        case .recession, .demandBoom: CLTone.accent
        case .energyShock, .tradeFracture, .productivitySlump: CLTone.warning
        case .currencyRun, .debtCrunch: CLTone.negative
        }
    }
}
