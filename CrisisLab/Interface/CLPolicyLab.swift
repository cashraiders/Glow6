import SwiftUI

struct CLPolicyLab: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var showsPresets = false
    @State private var showsProjection = false

    private var editedKeys: [CLPolicyKey] {
        CLPolicyKey.allCases.filter { abs(desk.draft[$0] - desk.run.policy[$0]) > 0.0001 }
    }

    var body: some View {
        let next = desk.run.forecast(with: desk.draft, quarters: 1).first
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                HStack(alignment: .top, spacing: 9) {
                    CLPageHeading(
                        section: desk.run.current.period,
                        title: "Policy lab",
                        subtitle: "Set your policy for the next quarter and compare its projected effects."
                    )
                    CLGlyphButton(symbol: "gearshape", label: "Settings") {
                        desk.showSettings = true
                    }
                }
                forecastCard(next)
                utilityRow
                policyGroup(
                    title: "Money & budget",
                    label: "Domestic policy",
                    keys: [.rate, .tax, .spending]
                )
                policyGroup(
                    title: "Industry & trade",
                    label: "Supply policy",
                    keys: [.production, .imports, .exports]
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 21)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            CLQuarterTray(nextPeriod: next?.period, title: "Commit & advance", action: desk.advance)
        }
        .sheet(isPresented: $showsPresets) {
            CLPolicyPlaybook()
        }
        .sheet(isPresented: $showsProjection) {
            CLPolicyProjection(run: desk.run, draft: desk.draft)
        }
    }

    private func forecastCard(_ forecast: CLSnapshot?) -> some View {
        let metrics: [CLMetric] = [.growth, .inflation, .unemployment]
        let current = desk.run.current
        return Button {
            showsProjection = true
        } label: {
            CLPanel(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        VStack(alignment: .leading, spacing: 5) {
                            CLKicker(text: forecast?.period ?? "Next quarter")
                            Text("Policy forecast")
                                .font(CLType.display(22))
                                .tracking(-0.5)
                                .foregroundStyle(CLTone.text)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(CLTone.accent)
                            .accessibilityHidden(true)
                    }
                    CLTechnicalDivider()
                    if textSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 12) {
                            forecastTiles(metrics, current: current, forecast: forecast)
                        }
                    } else {
                        HStack(alignment: .top, spacing: 9) {
                            forecastTiles(metrics, current: current, forecast: forecast)
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens comparison with current policy")
    }

    @ViewBuilder
    private func forecastTiles(_ metrics: [CLMetric], current: CLSnapshot, forecast: CLSnapshot?) -> some View {
        ForEach(metrics) { metric in
            CLProjectionTile(metric: metric, projected: forecast?[metric] ?? current[metric], current: current[metric])
        }
    }

    private var utilityRow: some View {
        let resetDisabled = editedKeys.isEmpty
        return VStack(alignment: .leading, spacing: 7) {
            if let edits = editLabel {
                CLSignalPill(title: edits, tint: CLTone.accent)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { utilityButtons(resetDisabled: resetDisabled) }
                VStack(spacing: 8) { utilityButtons(resetDisabled: resetDisabled) }
            }
        }
    }

    private var editLabel: String? {
        guard !editedKeys.isEmpty else { return nil }
        return editedKeys.count == 1 ? "1 pending adjustment" : "\(editedKeys.count) pending adjustments"
    }

    @ViewBuilder
    private func utilityButtons(resetDisabled: Bool) -> some View {
        CLControl(title: "Use a preset", symbol: "square.grid.2x2", primary: false) {
            showsPresets = true
        }
        CLControl(title: "Reset draft", symbol: "arrow.counterclockwise", primary: false) {
            desk.resetDraft()
        }
        .disabled(resetDisabled)
    }

    private func policyGroup(title: String, label: String, keys: [CLPolicyKey]) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            CLSectionHeading(title: title, caption: label)
            ForEach(keys) { key in
                CLPolicyDial(
                    key: key,
                    value: Binding(
                        get: { desk.draft[key] },
                        set: { desk.setPolicy(key, to: $0) }
                    ),
                    committed: desk.run.policy[key]
                )
            }
        }
    }
}

private struct CLProjectionTile: View {
    let metric: CLMetric
    let projected: Double
    let current: Double

    var body: some View {
        let change = projected - current
        VStack(alignment: .leading, spacing: 5) {
            Text(metric.name)
                .font(CLType.strong(12))
                .foregroundStyle(CLTone.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Text(metric.format(projected))
                .font(CLType.display(21))
                .tracking(-0.6)
                .foregroundStyle(CLTone.text)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Label(metric.formatChange(change), systemImage: CLMetricStyle.arrow(for: change))
                .font(CLType.mono(10))
                .foregroundStyle(CLMetricStyle.changeTint(for: metric, from: current, to: projected))
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct CLPolicyDial: View {
    let key: CLPolicyKey
    @Binding var value: Double
    let committed: Double

    private var changed: Bool {
        abs(committed - value) > 0.0001
    }

    var body: some View {
        CLPanel(padding: 13) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: key.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                        .frame(width: 34, height: 34)
                        .background(CLTone.accent.opacity(0.10), in: .rect(cornerRadius: 6))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(key.name)
                            .font(CLType.strong(16))
                            .foregroundStyle(CLTone.text)
                        if changed {
                            Text("Current \(key.format(committed))")
                                .font(CLType.mono(10))
                                .foregroundStyle(CLTone.muted)
                        }
                    }
                    Spacer(minLength: 4)
                    Text(key.format(value))
                        .font(CLType.display(24))
                        .tracking(-0.6)
                        .foregroundStyle(changed ? CLTone.accent : CLTone.text)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                        .accessibilityHidden(true)
                }
                Text(key.summary)
                    .font(CLType.body(13))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 9) {
                    CLPolicyStep(symbol: "minus", name: "Decrease \(key.name)") {
                        value = max(value - key.step, key.range.lowerBound)
                    }
                    .disabled(value <= key.range.lowerBound + 0.0001)
                    Slider(value: $value, in: key.range, step: key.step)
                        .tint(CLTone.accent)
                        .accessibilityLabel(key.name)
                        .accessibilityValue(key.format(value))
                        .accessibilityIdentifier("policy-slider-\(key.rawValue)")
                    CLPolicyStep(symbol: "plus", name: "Increase \(key.name)") {
                        value = min(value + key.step, key.range.upperBound)
                    }
                    .disabled(value >= key.range.upperBound - 0.0001)
                }
                HStack {
                    Text(key.format(key.range.lowerBound))
                    Spacer()
                    Text(key.format(key.range.upperBound))
                }
                .font(CLType.mono(10))
                .foregroundStyle(CLTone.muted)
                .padding(.horizontal, 44)
                .accessibilityHidden(true)
            }
        }
    }
}

private struct CLPolicyStep: View {
    let symbol: String
    let name: String
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isEnabled ? CLTone.accent : CLTone.muted.opacity(0.4))
                .frame(width: 44, height: 44)
                .background {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(CLTone.lifted)
                        .overlay {
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(CLTone.line, lineWidth: 1)
                        }
                        .frame(width: 32, height: 32)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
    }
}

private struct CLPolicyPlaybook: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CLSheetFrame(section: "Policy lab", name: "Policy presets") {
            Text("Apply a set of adjustments to your draft, then fine-tune individual levers.")
                .font(CLType.body(15))
                .foregroundStyle(CLTone.muted)
            ForEach(CLPreset.allCases) { preset in
                Button {
                    desk.apply(preset)
                    dismiss()
                } label: {
                    CLPanel(padding: 13) {
                        HStack(alignment: .top, spacing: 9) {
                            CLCaptionRow(symbol: preset.symbol, title: preset.name, detail: preset.summary)
                            Image(systemName: "arrow.down.left")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(CLTone.accent)
                                .accessibilityHidden(true)
                        }
                        .multilineTextAlignment(.leading)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Applies this preset to your policy draft")
            }
        }
    }
}

private struct CLPolicyProjection: View {
    let run: CLRun
    let draft: CLPolicy
    @State private var metric: CLMetric = .gdp
    @State private var quarters = 4

    var body: some View {
        let comparison = run.compare(with: draft, quarters: quarters)
        CLSheetFrame(section: "Policy lab", name: "Compare outcomes") {
            Text("Both forecasts start from the same quarter. Current policy holds your existing settings. Your draft uses the adjustments you made in the lab.")
                .font(CLType.body(14))
                .foregroundStyle(CLTone.muted)
                .fixedSize(horizontal: false, vertical: true)
            Picker("Forecast horizon", selection: $quarters) {
                Text("2 quarters").tag(2)
                Text("4 quarters").tag(4)
                Text("8 quarters").tag(8)
            }
            .pickerStyle(.segmented)
            CLPanel {
                VStack(alignment: .leading, spacing: 12) {
                    Menu {
                        Picker("Indicator", selection: $metric) {
                            ForEach(CLMetric.allCases) { indicator in
                                Label(indicator.name, systemImage: indicator.symbol)
                                    .tag(indicator)
                            }
                        }
                    } label: {
                        HStack {
                            Text(metric.name)
                                .font(CLType.strong(18))
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(CLTone.accent)
                        .frame(minHeight: 34)
                        .contentShape(.rect)
                    }
                    .accessibilityLabel("Indicator, \(metric.name)")
                    CLMetricChart(
                        metric: metric,
                        series: [
                            CLPlotSeries(name: "Current policy", snapshots: [run.current] + comparison.baseline, tint: CLTone.muted, dashed: true),
                            CLPlotSeries(name: "Your draft", snapshots: [run.current] + comparison.proposal)
                        ],
                        height: 155,
                        shaded: false
                    )
                    HStack(spacing: 12) {
                        CLChartKey(title: "Current policy", tint: CLTone.muted, dashed: true)
                        CLChartKey(title: "Your draft")
                    }
                }
            }
            CLSectionHeading(title: "End-of-horizon difference")
            CLPanel {
                VStack(spacing: 15) {
                    ForEach([CLMetric.gdp, .inflation, .unemployment, .wellbeing, .debt]) { indicator in
                        projectionDelta(
                            indicator,
                            change: comparison.difference(for: indicator),
                            improved: comparison.improved(indicator)
                        )
                    }
                }
            }
        }
    }

    private func projectionDelta(_ indicator: CLMetric, change: Double, improved: Bool) -> some View {
        HStack(spacing: 12) {
            Label(indicator.name, systemImage: indicator.symbol)
                .font(CLType.strong(13))
                .foregroundStyle(CLTone.text)
            Spacer(minLength: 2)
            Text(indicator.formatChange(change))
                .font(CLType.mono(12))
                .foregroundStyle(abs(change) < 0.05 ? CLTone.muted : CLMetricStyle.tint(forImprovement: improved))
        }
        .accessibilityElement(children: .combine)
    }
}
