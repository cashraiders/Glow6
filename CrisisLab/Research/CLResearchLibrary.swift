import SwiftUI

private enum CLResearchSection: String, CaseIterable {
    case lab = "Experiments"
    case glossary = "Glossary"
}

struct CLResearchLibrary: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss
    @State private var section: CLResearchSection = .lab
    @State private var scenario: CLScenario = .openEconomy
    @State private var lever: CLPolicyKey = .rate
    @State private var selectedDrill: CLDrillBlueprint?
    @State private var filter = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    CLBriefHeader(eyebrow: "Field studies", title: "Research Library")
                    CLDismissButton { dismiss() }
                }
                Picker("Research section", selection: $section) {
                    ForEach(CLResearchSection.allCases, id: \.self) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                if section == .lab {
                    experimentIndex
                } else {
                    glossary
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background { CLBackdrop() }
        .background(CLTone.ink.ignoresSafeArea())
        .sheet(item: $selectedDrill) { drill in
            CLDrillSheet(experiment: drill.experiment())
        }
    }

    private var experimentIndex: some View {
        VStack(alignment: .leading, spacing: 15) {
            CLGlassBox {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Mastery")
                            .font(CLType.strong(18))
                            .foregroundStyle(CLTone.text)
                        Spacer()
                        Text("\(desk.training.correct.count) / \(CLDrillIndex.count)")
                            .font(CLType.mono(12))
                            .foregroundStyle(CLTone.accent)
                    }
                    ProgressView(value: Double(desk.training.correct.count), total: Double(CLDrillIndex.count))
                        .tint(CLTone.accent)
                        .accessibilityLabel("Experiment mastery")
                    Text("Predict the effect of one policy change, then reveal both simulated outcomes.")
                        .font(CLType.body(15))
                        .foregroundStyle(CLTone.muted)
                }
                .padding(15)
            }
            HStack(spacing: 8) {
                selector(title: "Scenario", selection: $scenario, options: CLScenario.allCases, name: \.name)
                selector(title: "Policy lever", selection: $lever, options: CLPolicyKey.allCases, name: \.name)
            }
            LazyVStack(spacing: 8) {
                ForEach(CLDrillIndex.cases(for: scenario, lever: lever)) { drill in
                    exerciseRow(drill)
                }
            }
        }
    }

    private var glossary: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(CLTone.accent)
                TextField("Search terms", text: $filter)
                    .font(CLType.body(17))
                    .foregroundStyle(CLTone.text)
                    .submitLabel(.search)
                if !filter.isEmpty {
                    Button {
                        filter = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(CLTone.muted)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 50)
            .background(CLTone.surface)
            .overlay { Rectangle().strokeBorder(CLTone.line).allowsHitTesting(false) }
            let terms = CLGlossaryTerm.all.filter { $0.matches(filter) }
            if terms.isEmpty {
                ContentUnavailableView.search(text: filter)
            } else {
                ForEach(terms) { term in
                    CLGlossaryRow(term: term)
                }
            }
        }
    }

    private func selector<Option: Identifiable & Hashable>(
        title: String,
        selection: Binding<Option>,
        options: [Option],
        name: KeyPath<Option, String>
    ) -> some View {
        Menu {
            Picker(title, selection: selection) {
                ForEach(options) { option in
                    Text(option[keyPath: name]).tag(option)
                }
            }
        } label: {
            CLGlassBox {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title.uppercased())
                        .font(CLType.mono(9))
                        .foregroundStyle(CLTone.muted)
                    HStack(spacing: 5) {
                        Text(selection.wrappedValue[keyPath: name])
                            .font(CLType.strong(15))
                            .foregroundStyle(CLTone.text)
                        Spacer(minLength: 3)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(CLTone.accent)
                    }
                }
                .padding(11)
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
        .accessibilityLabel("\(title), \(selection.wrappedValue[keyPath: name])")
    }

    private func exerciseRow(_ drill: CLDrillBlueprint) -> some View {
        let complete = desk.training.correct.contains(drill.id)
        let attempts = desk.training.attempts[drill.id, default: 0]

        return Button {
            selectedDrill = drill
        } label: {
            CLGlassBox {
                HStack(spacing: 11) {
                    Image(systemName: complete ? "checkmark.circle.fill" : drill.metric.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(complete ? CLTone.positive : CLTone.accent)
                        .frame(width: 23)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(drill.experimentsTitle)
                            .font(CLType.strong(16))
                            .foregroundStyle(CLTone.text)
                        if complete || attempts > 0 {
                            Text(complete ? "MASTERED" : "ATTEMPTED")
                                .font(CLType.mono(8))
                                .foregroundStyle(CLTone.muted)
                        }
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 13)
                .frame(minHeight: 49)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }
}

private struct CLDrillSheet: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss
    @State private var answer: CLExperimentAnswer?
    let experiment: CLExperiment

    private var blueprint: CLDrillBlueprint { experiment.blueprint }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                HStack(alignment: .top) {
                    CLBriefHeader(eyebrow: blueprint.scenario.name, title: blueprint.metric.name)
                    CLDismissButton { dismiss() }
                }
                CLGlassBox {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(experiment.question)
                            .font(CLType.display(27))
                            .foregroundStyle(CLTone.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Starting \(blueprint.metric.name.lowercased()): \(blueprint.metric.format(experiment.baseline))")
                            .font(CLType.mono(11))
                            .foregroundStyle(CLTone.accent)
                        Text("Keep every other policy lever at its starting level.")
                            .font(CLType.body(15))
                            .foregroundStyle(CLTone.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(15)
                }
                if let answer {
                    result(answer)
                    CLActionButton(title: "Back to Experiments", icon: "arrow.left", emphasized: false) {
                        dismiss()
                    }
                } else {
                    Text("CHOOSE AN OUTCOME")
                        .font(CLType.mono(10))
                        .tracking(1.3)
                        .foregroundStyle(CLTone.muted)
                    ForEach(CLExperimentAnswer.allCases) { choice in
                        answerButton(choice)
                    }
                }
            }
            .padding(20)
        }
        .background { CLBackdrop() }
        .background(CLTone.ink.ignoresSafeArea())
    }

    private func answerButton(_ choice: CLExperimentAnswer) -> some View {
        let setting = experiment.measurement(for: choice).map { blueprint.lever.format($0.setting) }

        return Button {
            answer = choice
            desk.recordAnswer(blueprint.id, correct: choice == experiment.correct)
        } label: {
            CLGlassBox {
                HStack {
                    Text(choice.title)
                        .font(CLType.strong(18))
                        .foregroundStyle(CLTone.text)
                    Spacer()
                    if let setting {
                        Text(setting)
                            .font(CLType.mono(11))
                            .foregroundStyle(CLTone.accent)
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                }
                .padding(.horizontal, 15)
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("answer-\(choice.rawValue)")
    }

    private func result(_ choice: CLExperimentAnswer) -> some View {
        let isCorrect = choice == experiment.correct

        return CLGlassBox {
            VStack(alignment: .leading, spacing: 12) {
                Text(isCorrect ? "Correct" : "Result: \(experiment.correct.title)")
                    .font(CLType.display(27))
                    .foregroundStyle(isCorrect ? CLTone.positive : CLTone.warning)
                    .accessibilityIdentifier("experiment-result")
                measurementRow(.lower)
                measurementRow(.higher)
                Text(experiment.resultSummary)
                    .font(CLType.body(15))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(15)
        }
    }

    @ViewBuilder
    private func measurementRow(_ choice: CLExperimentAnswer) -> some View {
        if let measure = experiment.measurement(for: choice) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(choice.title) · \(blueprint.lever.format(measure.setting))")
                    .font(CLType.strong(16))
                    .foregroundStyle(CLTone.text)
                Spacer()
                Text(blueprint.metric.format(measure.outcome))
                    .font(CLType.mono(12))
                    .foregroundStyle(CLTone.accent)
            }
        }
    }
}

private struct CLGlossaryTerm: Identifiable {
    let name: String
    let explanation: String
    var id: String { name }

    static let all: [Self] = (
        CLMetric.allCases.map { Self(name: $0.name, explanation: $0.summary) } +
        CLPolicyKey.allCases.map { Self(name: $0.name, explanation: $0.summary) } +
        [
            Self(name: "Automatic stabilizers", explanation: "Tax receipts typically fall in a recession while support spending rises. This helps cushion incomes and can widen the deficit."),
            Self(name: "External shock", explanation: "A sudden change in conditions outside the government’s plan. In CrisisLab a shock weakens over time, while its consequences can persist."),
            Self(name: "Fiscal space", explanation: "Capacity to fund spending or absorb a deficit without putting excessive pressure on public finances or borrowing costs."),
            Self(name: "Monetary transmission", explanation: "The path from a policy rate to economic activity through borrowing costs, savings, spending, expectations and the currency."),
            Self(name: "Real interest rate", explanation: "A nominal interest rate adjusted for inflation. A simple approximation subtracts expected inflation from the nominal rate."),
            Self(name: "Recession", explanation: "A broad decline in economic activity. Growth, employment and household confidence can weaken together."),
            Self(name: "Stagflation", explanation: "High inflation alongside weak growth. A supply shock can raise firms’ costs while reducing what the economy can produce."),
            Self(name: "Terms of trade", explanation: "The price of exports relative to imports. A deterioration means the economy must export more to afford the same imports.")
        ]
    ).sorted { $0.name < $1.name }

    func matches(_ filter: String) -> Bool {
        let term = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty || name.localizedCaseInsensitiveContains(term) || explanation.localizedCaseInsensitiveContains(term)
    }
}

private struct CLGlossaryRow: View {
    @State private var expanded = false
    let term: CLGlossaryTerm

    var body: some View {
        CLGlassBox {
            DisclosureGroup(isExpanded: $expanded) {
                Text(term.explanation)
                    .font(CLType.body(16))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 7)
                    .padding(.bottom, 4)
            } label: {
                Text(term.name)
                    .font(CLType.strong(17))
                    .foregroundStyle(CLTone.text)
                    .frame(minHeight: 30, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .tint(CLTone.accent)
        }
    }
}
