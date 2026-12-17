import Charts
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

private struct CLReportFile: Transferable {
    let csv: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { file in
            Data(file.csv.utf8)
        }
        .suggestedFileName("CrisisLab-Quarterly-Report")
    }
}

private enum CLReportSection: String, CaseIterable {
    case timeline = "Timeline"
    case archive = "Archive"
}

struct CLReportsScreen: View {
    @Environment(CLDesk.self) private var desk
    @State private var section: CLReportSection = .timeline
    @State private var metric: CLMetric = .growth
    @State private var selectedReport: CLQuarterReport?
    @State private var selectedArchive: CLRun?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top, spacing: 10) {
                    CLBriefHeader(eyebrow: "Decision journal", title: "Reports")
                    researchButton
                    CLDismissButton("Settings", icon: "gearshape") {
                        desk.showSettings = true
                    }
                }
                Picker("Report section", selection: $section) {
                    ForEach(CLReportSection.allCases, id: \.self) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                if section == .timeline {
                    timeline
                } else {
                    archive
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $selectedReport) { report in
            CLQuarterDetails(report: report)
        }
        .sheet(item: $selectedArchive) { run in
            CLArchivedReport(run: run)
        }
    }

    private var researchButton: some View {
        CLDismissButton("Research Library", icon: "books.vertical") {
            desk.showResearch = true
        }
        .accessibilityIdentifier("open-research")
    }

    @ViewBuilder
    private var timeline: some View {
        if desk.run.reports.isEmpty {
            CLGlassBox {
                VStack(alignment: .leading, spacing: 15) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 27, weight: .medium))
                        .foregroundStyle(CLTone.accent)
                    Text("Your journal starts next quarter.")
                        .font(CLType.display(28))
                        .foregroundStyle(CLTone.text)
                    Text("Advance the simulation to log your policy choices and their effects.")
                        .font(CLType.body(16))
                        .foregroundStyle(CLTone.muted)
                    CLActionButton(title: "Open Policy Lab", icon: "arrow.right") {
                        desk.select(.policy)
                    }
                }
                .padding(17)
            }
        } else {
            CLReportChart(snapshots: desk.run.snapshots, metric: $metric)
            HStack {
                CLReportTag(text: "QUARTER LOG")
                Spacer()
                share(desk.run)
            }
            LazyVStack(spacing: 8) {
                ForEach(desk.run.reports.reversed()) { report in
                    Button {
                        selectedReport = report
                    } label: {
                        CLLogRow(
                            label: report.snapshot.period.uppercased(),
                            title: report.headline,
                            subtitle: "Stability score \(report.snapshot.score)/100"
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var archive: some View {
        if desk.archived.isEmpty {
            CLGlassBox {
                VStack(alignment: .leading, spacing: 12) {
                    Text("No archived simulations")
                        .font(CLType.display(25))
                        .foregroundStyle(CLTone.text)
                    Text("Whenever you start a new scenario, the previous run appears here if you completed at least one quarter.")
                        .font(CLType.body(16))
                        .foregroundStyle(CLTone.muted)
                    CLActionButton(title: "Browse Scenarios", icon: "arrow.right", emphasized: false) {
                        desk.select(.scenarios)
                    }
                }
                .padding(17)
            }
        } else {
            LazyVStack(spacing: 8) {
                ForEach(desk.archived) { run in
                    Button {
                        selectedArchive = run
                    } label: {
                        CLLogRow(
                            label: run.current.period.uppercased(),
                            title: run.scenario.name,
                            subtitle: "\(run.reports.count) completed quarters"
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func share(_ run: CLRun) -> some View {
        ShareLink(item: CLReportFile(csv: run.csv()), preview: SharePreview("Quarterly report")) {
            Label("Export CSV", systemImage: "square.and.arrow.up")
                .font(CLType.strong(15))
                .foregroundStyle(CLTone.accent)
                .padding(.horizontal, 2)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

private struct CLReportTag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(CLType.mono(10))
            .tracking(1.25)
            .foregroundStyle(CLTone.accent)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct CLLogRow: View {
    let label: String
    let title: String
    let subtitle: String

    var body: some View {
        CLGlassBox {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(label)
                        .font(CLType.mono(10))
                        .foregroundStyle(CLTone.accent)
                    Text(title)
                        .font(CLType.strong(19))
                        .foregroundStyle(CLTone.text)
                    Text(subtitle)
                        .font(CLType.body(14))
                        .foregroundStyle(CLTone.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(CLTone.accent)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .contentShape(Rectangle())
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CLReportChart: View {
    let snapshots: [CLSnapshot]
    @Binding var metric: CLMetric

    var body: some View {
        CLGlassBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    CLReportTag(text: "HISTORICAL SERIES")
                    Spacer()
                    Picker("Indicator", selection: $metric) {
                        ForEach(CLMetric.allCases) { item in
                            Text(item.name).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(CLTone.accent)
                }
                if let latest = snapshots.last {
                    Text(metric.format(latest[metric]))
                        .font(CLType.display(32))
                        .foregroundStyle(CLTone.text)
                        .accessibilityLabel("Latest \(metric.name): \(metric.format(latest[metric]))")
                }
                historicalChart
            }
            .padding(14)
        }
    }

    private var historicalChart: some View {
        Chart(snapshots) { point in
            LineMark(
                x: .value("Quarter", point.quarter),
                y: .value(metric.name, point[metric])
            )
            .foregroundStyle(CLTone.accent)
            if point.quarter == snapshots.last?.quarter {
                PointMark(
                    x: .value("Quarter", point.quarter),
                    y: .value(metric.name, point[metric])
                )
                .foregroundStyle(CLTone.accent)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { value in
                AxisGridLine().foregroundStyle(CLTone.line)
                AxisValueLabel {
                    if let quarter = value.as(Int.self) {
                        Text(quarter == 0 ? "Start" : "Q\(quarter)")
                    }
                }
                .foregroundStyle(CLTone.muted)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(CLTone.line)
                AxisValueLabel {
                    if let level = value.as(Double.self) {
                        Text(metric.format(level))
                    }
                }
                .foregroundStyle(CLTone.muted)
            }
        }
        .chartYScale(domain: chartRange)
        .frame(height: 164)
        .accessibilityLabel("\(metric.name) history")
    }

    private var chartRange: ClosedRange<Double> {
        let values = snapshots.map { $0[metric] }
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? 1
        let padding = max(abs(maximum - minimum) * 0.18, abs(maximum) * 0.025, 0.15)
        return (minimum - padding)...(maximum + padding)
    }
}

private struct CLQuarterDetails: View {
    @Environment(\.dismiss) private var dismiss
    let report: CLQuarterReport

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                HStack(alignment: .top) {
                    CLBriefHeader(eyebrow: report.snapshot.period, title: report.headline, summary: report.summary)
                    CLDismissButton { dismiss() }
                }
                indicatorRows
                driverRows
                policyRows
            }
            .padding(20)
        }
        .background { CLBackdrop() }
        .background(CLTone.ink.ignoresSafeArea())
    }

    private var indicatorRows: some View {
        VStack(alignment: .leading, spacing: 9) {
            CLReportTag(text: "CHANGES THIS QUARTER")
            CLGlassBox {
                VStack(spacing: 0) {
                    ForEach(CLMetric.allCases) { metric in
                        let delta = report.snapshot[metric] - report.previous[metric]
                        CLReportLine(title: metric.name, value: metric.format(report.snapshot[metric]), extra: metric.formatChange(delta))
                    }
                }
            }
        }
    }

    private var driverRows: some View {
        VStack(alignment: .leading, spacing: 9) {
            CLReportTag(text: "GROWTH DRIVERS")
            ForEach(report.drivers) { driver in
                CLGlassBox {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(driver.name)
                                .font(CLType.strong(18))
                                .foregroundStyle(CLTone.text)
                            Spacer()
                            Text(CLMetric.growth.formatChange(driver.impact))
                                .font(CLType.mono(11))
                                .foregroundStyle(driver.impact >= 0 ? CLTone.positive : CLTone.negative)
                        }
                        Text(driver.summary)
                            .font(CLType.body(15))
                            .foregroundStyle(CLTone.muted)
                    }
                    .padding(13)
                }
            }
        }
    }

    private var policyRows: some View {
        VStack(alignment: .leading, spacing: 9) {
            CLReportTag(text: "ENACTED POLICY")
            CLGlassBox {
                VStack(spacing: 0) {
                    ForEach(CLPolicyKey.allCases) { key in
                        CLReportLine(title: key.name, value: key.format(report.policy[key]))
                    }
                }
            }
        }
    }
}

private struct CLReportLine: View {
    let title: String
    let value: String
    var extra: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Text(title)
                .font(CLType.body(16))
                .foregroundStyle(CLTone.text)
            Spacer()
            Text(value)
                .font(CLType.strong(15))
                .foregroundStyle(CLTone.text)
            if let extra {
                Text(extra)
                    .font(CLType.mono(10))
                    .foregroundStyle(CLTone.muted)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .overlay(alignment: .bottom) {
            Rectangle().fill(CLTone.line).frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CLArchivedReport: View {
    @Environment(\.dismiss) private var dismiss
    @State private var metric: CLMetric = .growth
    @State private var selectedReport: CLQuarterReport?
    let run: CLRun

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    CLBriefHeader(eyebrow: "Archived simulation", title: run.scenario.name)
                    CLDismissButton { dismiss() }
                }
                CLReportChart(snapshots: run.snapshots, metric: $metric)
                ShareLink(item: CLReportFile(csv: run.csv()), preview: SharePreview("Quarterly report")) {
                    Label("Export CSV", systemImage: "square.and.arrow.up")
                        .font(CLType.strong(15))
                        .foregroundStyle(CLTone.accent)
                        .frame(minHeight: 44)
                }
                ForEach(run.reports.reversed()) { report in
                    Button {
                        selectedReport = report
                    } label: {
                        CLLogRow(label: report.snapshot.period, title: report.headline, subtitle: report.summary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .sheet(item: $selectedReport) { report in
            CLQuarterDetails(report: report)
        }
        .background { CLBackdrop() }
        .background(CLTone.ink.ignoresSafeArea())
    }
}
