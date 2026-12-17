import SwiftUI

struct CLDashboard: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selectedMetric: CLMetric?
    @State private var showsPulse = false

    private let headlineMetrics: [CLMetric] = [.inflation, .unemployment, .currency, .wellbeing, .debt, .trade]

    var body: some View {
        let run = desk.run
        let projection = run.forecast(with: desk.draft)
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                masthead
                titleBlock(for: run)
                outputCard(for: run, projection: projection)
                indicators(for: run)
                marketPulse
                currentRunCard(run)
                if let report = run.reports.last {
                    latestReport(report)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 5)
            .padding(.bottom, 21)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            CLQuarterTray(nextPeriod: projection.first?.period, action: desk.advance)
        }
        .sheet(item: $selectedMetric) { metric in
            CLMetricInspection(metric: metric, run: desk.run, draft: desk.draft)
        }
        .sheet(isPresented: $showsPulse) {
            CLMarketInspection()
        }
    }

    private var masthead: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(CLTone.ink)
                .frame(width: 33, height: 33)
                .background(CLTone.accent, in: .rect(cornerRadius: 5))
                .accessibilityHidden(true)
            Text("CRISISLAB")
                .font(CLType.strong(16))
                .tracking(0.9)
                .foregroundStyle(CLTone.text)
                .accessibilityLabel("Crisis Lab")
            Spacer(minLength: 0)
            if !textSize.isAccessibilitySize {
                Button {
                    showsPulse = true
                } label: {
                    CLSignalPill(title: desk.wireStatus.label, tint: desk.wireStatus.interfaceTint, dot: true)
                        .padding(.vertical, 8)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the market feed")
                .accessibilityIdentifier("wire-status")
            }
            CLGlyphButton(symbol: "gearshape", label: "Settings") {
                desk.showSettings = true
            }
        }
    }

    private func titleBlock(for run: CLRun) -> some View {
        ZStack(alignment: .trailing) {
            if !textSize.isAccessibilitySize {
                CLWireGlobe()
                    .frame(width: 145, height: 140)
                    .padding(.trailing, 1)
                    .offset(y: -2)
            }
            VStack(alignment: .leading, spacing: 9) {
                CLKicker(text: run.current.period)
                Text("Economy\noverview")
                    .font(CLType.display(45))
                    .tracking(-2.2)
                    .lineSpacing(-3)
                    .foregroundStyle(CLTone.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                ViewThatFits(in: .horizontal) {
                    HStack { runLabels(run) }
                    VStack(alignment: .leading) { runLabels(run) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 2)
        .padding(.bottom, 1)
    }

    @ViewBuilder
    private func runLabels(_ run: CLRun) -> some View {
        Label {
            Text(run.scenario.name)
                .font(CLType.body(13))
        } icon: {
            Image(systemName: "globe.americas")
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(CLTone.muted)
        if run.isRecession {
            CLSignalPill(title: "Recession", tint: CLTone.warning)
                .accessibilityLabel("The economy is in recession")
        }
    }

    private func outputCard(for run: CLRun, projection: [CLSnapshot]) -> some View {
        CLPanel(padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    selectedMetric = .gdp
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 4) {
                            CLKicker(text: "Real gross domestic product", tint: CLTone.muted)
                            Text(CLMetric.gdp.format(run.current[.gdp]))
                                .font(CLType.display(37))
                                .tracking(-1.5)
                                .foregroundStyle(CLTone.text)
                                .contentTransition(.numericText())
                                .minimumScaleFactor(0.68)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 7) {
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(CLTone.accent)
                            growthBadge(run.current[.growth])
                        }
                    }
                    .frame(minHeight: 55)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens real GDP details")
                CLMetricChart(
                    metric: .gdp,
                    series: [
                        CLPlotSeries(name: "Actual", snapshots: Array(run.snapshots.suffix(7))),
                        CLPlotSeries(name: "Forecast", snapshots: [run.current] + projection, tint: CLTone.accent.opacity(0.72), dashed: true)
                    ],
                    height: 109
                )
                HStack(spacing: 12) {
                    CLChartKey(title: "Actual")
                    CLChartKey(title: "Forecast", tint: CLTone.accent.opacity(0.72), dashed: true)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func growthBadge(_ value: Double) -> some View {
        let tint = CLMetricStyle.changeTint(for: .growth, from: 0, to: value)
        return CLSignalPill(title: CLMetric.growth.format(value), tint: tint)
            .accessibilityLabel("GDP growth, \(CLMetric.growth.format(value))")
    }

    private func indicators(for run: CLRun) -> some View {
        let columnCount = textSize.isAccessibilitySize ? 1 : 2
        let columns = Array(repeating: GridItem(.flexible(), spacing: 9, alignment: .top), count: columnCount)
        return VStack(alignment: .leading, spacing: 10) {
            CLSectionHeading(title: "Key indicators", caption: run.current.period)
            LazyVGrid(columns: columns, spacing: 9) {
                ForEach(headlineMetrics) { metric in
                    Button {
                        selectedMetric = metric
                    } label: {
                        CLIndicatorTile(metric: metric, run: run)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens historical data and forecast")
                }
            }
        }
    }

    private var marketPulse: some View {
        VStack(alignment: .leading, spacing: 10) {
            CLSectionHeading(title: "Market pulse")
            Button {
                showsPulse = true
            } label: {
                CLPanel(tint: desk.pulse.interfaceTint, padding: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: desk.pulse.interfaceSymbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(desk.pulse.interfaceTint)
                            .frame(width: 36, height: 36)
                            .background(desk.pulse.interfaceTint.opacity(0.10), in: .rect(cornerRadius: 6))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(desk.pulse.title)
                                .font(CLType.strong(15))
                                .foregroundStyle(CLTone.text)
                            Text(desk.pulse.summary)
                                .font(CLType.body(13))
                                .foregroundStyle(CLTone.muted)
                                .multilineTextAlignment(.leading)
                                .lineLimit(3)
                        }
                        Spacer(minLength: 3)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(CLTone.muted)
                            .padding(.top, 5)
                            .accessibilityHidden(true)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the market feed")
        }
    }

    private func currentRunCard(_ run: CLRun) -> some View {
        Button {
            desk.select(.scenarios)
        } label: {
            CLPanel(padding: 14) {
                HStack(alignment: .center, spacing: 13) {
                    VStack(alignment: .leading, spacing: 8) {
                        CLKicker(text: "Stability index")
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(run.current.score)")
                                .font(CLType.display(30))
                                .tracking(-0.9)
                                .foregroundStyle(CLTone.text)
                                .contentTransition(.numericText())
                            Text("/ 100")
                                .font(CLType.mono(11))
                                .foregroundStyle(CLTone.muted)
                        }
                        CLMeter(progress: Double(run.current.score) / 100)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the active scenario and objectives")
    }

    private func latestReport(_ report: CLQuarterReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            CLSectionHeading(title: "Latest briefing")
            Button {
                desk.select(.reports)
            } label: {
                CLPanel(padding: 15) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            Text(report.headline)
                                .font(CLType.strong(17))
                                .foregroundStyle(CLTone.text)
                            Spacer(minLength: 8)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(CLTone.accent)
                                .accessibilityHidden(true)
                        }
                        Text(report.summary)
                            .font(CLType.body(13))
                            .foregroundStyle(CLTone.muted)
                    }
                    .multilineTextAlignment(.leading)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens quarter reports")
        }
    }
}

struct CLQuarterTray: View {
    let nextPeriod: String?
    var title = "Advance quarter"
    let action: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            CLTechnicalDivider()
            HStack(spacing: 10) {
                if let nextPeriod {
                    VStack(alignment: .leading, spacing: 3) {
                        CLKicker(text: "Next period", tint: CLTone.muted)
                        Text(nextPeriod)
                            .font(CLType.strong(14))
                            .foregroundStyle(CLTone.text)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityElement(children: .combine)
                }
                CLControl(title: title, symbol: "arrow.right", action: action)
                    .accessibilityIdentifier("advance-quarter")
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
        }
        .frame(maxWidth: .infinity)
        .background(CLTone.ink.opacity(0.91))
        .background(.ultraThinMaterial)
    }
}

private struct CLIndicatorTile: View {
    let metric: CLMetric
    let run: CLRun

    private var change: Double? {
        run.previous.map { run.current[metric] - $0[metric] }
    }

    var body: some View {
        CLPanel(padding: 11, radius: 8) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5) {
                    Image(systemName: metric.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(CLTone.accent)
                        .accessibilityHidden(true)
                    Text(metric.name)
                        .font(CLType.strong(12))
                        .foregroundStyle(CLTone.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Spacer(minLength: 0)
                }
                Text(metric.format(run.current[metric]))
                    .font(CLType.display(23))
                    .tracking(-0.64)
                    .foregroundStyle(CLTone.text)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
                HStack(spacing: 5) {
                    if let change {
                        Image(systemName: CLMetricStyle.arrow(for: change))
                            .font(.system(size: 8, weight: .semibold))
                            .accessibilityHidden(true)
                        Text(metric.formatChange(change))
                            .font(CLType.mono(10))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    } else {
                        Text("Baseline")
                            .font(CLType.mono(10))
                    }
                    Spacer(minLength: 2)
                    CLMicroPlot(values: run.snapshots.suffix(6).map { $0[metric] })
                        .frame(width: 42, height: 12)
                }
                .foregroundStyle(
                    run.previous.map { CLMetricStyle.changeTint(for: metric, from: $0[metric], to: run.current[metric]) }
                        ?? CLTone.muted
                )
            }
            .frame(minHeight: 70)
        }
        .accessibilityElement(children: .combine)
    }
}

struct CLMetricInspection: View {
    let metric: CLMetric
    let run: CLRun
    let draft: CLPolicy

    var body: some View {
        let outlook = run.forecast(with: draft)
        CLSheetFrame(section: "Economic indicator", name: metric.name) {
            Text(metric.summary)
                .font(CLType.body(15))
                .foregroundStyle(CLTone.muted)
                .fixedSize(horizontal: false, vertical: true)
            CLPanel {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(metric.format(run.current[metric]))
                            .font(CLType.display(33))
                            .foregroundStyle(CLTone.text)
                        Spacer(minLength: 4)
                        CLSignalPill(title: run.current.period)
                    }
                    CLMetricChart(
                        metric: metric,
                        series: [
                            CLPlotSeries(name: "Actual", snapshots: Array(run.snapshots.suffix(12))),
                            CLPlotSeries(name: "Forecast", snapshots: [run.current] + outlook, tint: CLTone.accent.opacity(0.62), dashed: true)
                        ],
                        height: 166
                    )
                    HStack(spacing: 12) {
                        CLChartKey(title: "Actual")
                        CLChartKey(title: "Forecast", tint: CLTone.accent.opacity(0.62), dashed: true)
                    }
                }
            }
            CLSectionHeading(title: "Recent readings")
            CLPanel {
                VStack(spacing: 13) {
                    ForEach(Array(run.snapshots.suffix(6).reversed())) { reading in
                        HStack {
                            Text(reading.period)
                                .font(CLType.body(14))
                                .foregroundStyle(CLTone.muted)
                            Spacer()
                            Text(metric.format(reading[metric]))
                                .font(CLType.mono(13))
                                .foregroundStyle(CLTone.text)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

private struct CLMarketInspection: View {
    @Environment(CLDesk.self) private var desk

    var body: some View {
        CLSheetFrame(section: "Market feed", name: "Market pulse") {
            CLSignalPill(title: desk.wireStatus.label, tint: desk.wireStatus.interfaceTint, dot: true)
            CLPanel(tint: desk.pulse.interfaceTint) {
                VStack(alignment: .leading, spacing: 12) {
                    CLCaptionRow(symbol: desk.pulse.interfaceSymbol, title: desk.pulse.title, detail: desk.pulse.summary, tint: desk.pulse.interfaceTint)
                    CLTechnicalDivider()
                    CLCaptionRow(symbol: "chart.xyaxis.line", title: "Economic impact", detail: desk.pulse.impact)
                    if let assessment = desk.wireAssessment, !assessment.isEmpty {
                        CLTechnicalDivider()
                        CLCaptionRow(symbol: "magnifyingglass", title: "Quarter assessment", detail: assessment)
                            .accessibilityIdentifier("wire-assessment")
                    }
                }
            }
            if desk.wireStatus != .live {
                CLControl(title: "Reconnect", symbol: "arrow.clockwise", primary: false) {
                    desk.reconnect()
                }
            }
        }
    }
}
