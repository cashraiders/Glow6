import Charts
import SwiftUI

struct CLPlotSeries: Identifiable {
    let name: String
    let snapshots: [CLSnapshot]
    var tint = CLTone.accent
    var dashed = false

    var id: String { name }
}

struct CLMetricChart: View {
    let metric: CLMetric
    let series: [CLPlotSeries]
    var height: CGFloat = 142
    var shaded = true
    @State private var selectedQuarter: Int?

    private var snapshots: [CLSnapshot] {
        series.flatMap(\.snapshots)
    }

    private var xRange: ClosedRange<Int> {
        let minimum = snapshots.map(\.quarter).min() ?? 0
        let maximum = snapshots.map(\.quarter).max() ?? 1
        return minimum...max(minimum + 1, maximum)
    }

    private var yRange: ClosedRange<Double> {
        let values = snapshots.map { $0[metric] }
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? minimum + 1
        let distance = max(maximum - minimum, abs(maximum) * 0.025, 0.30)
        return (minimum - distance * 0.27)...(maximum + distance * 0.29)
    }

    private var ticks: [Int] {
        let gap = max(1, Int((Double(xRange.count) / 4).rounded(.up)))
        let values = Array(stride(from: xRange.lowerBound, to: xRange.upperBound, by: gap))
        return values + [xRange.upperBound]
    }

    private var selectedSnapshot: CLSnapshot? {
        snapshots.first { $0.quarter == selectedQuarter }
    }

    var body: some View {
        Chart {
            if shaded, let area = series.last {
                ForEach(area.snapshots) { point in
                    AreaMark(
                        x: .value("Quarter", point.quarter),
                        yStart: .value("Minimum", yRange.lowerBound),
                        yEnd: .value(metric.name, point[metric])
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [area.tint.opacity(0.27), area.tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.monotone)
                }
            }

            ForEach(series) { group in
                ForEach(group.snapshots) { point in
                    LineMark(
                        x: .value("Quarter", point.quarter),
                        y: .value(metric.name, point[metric]),
                        series: .value("Series", group.name)
                    )
                    .lineStyle(StrokeStyle(lineWidth: group.dashed ? 1.65 : 2.4, lineCap: .round, dash: group.dashed ? [4, 5] : []))
                    .foregroundStyle(group.tint)
                    .interpolationMethod(.monotone)
                    if point.quarter == group.snapshots.last?.quarter || point.quarter == selectedQuarter {
                        PointMark(
                            x: .value("Quarter", point.quarter),
                            y: .value(metric.name, point[metric])
                        )
                        .symbolSize(group.dashed ? 18 : 34)
                        .foregroundStyle(group.tint)
                    }
                }
            }

            if let selectedSnapshot {
                RuleMark(x: .value("Selected quarter", selectedSnapshot.quarter))
                    .foregroundStyle(CLTone.muted.opacity(0.73))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 4]))
            }
        }
        .chartXScale(domain: xRange)
        .chartYScale(domain: yRange)
        .chartXAxis {
            AxisMarks(values: ticks) { value in
                let quarter = value.as(Int.self) ?? xRange.lowerBound
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [2, 4]))
                    .foregroundStyle(CLTone.line)
                AxisValueLabel(centered: false, anchor: axisAnchor(quarter), collisionResolution: .disabled) {
                    Text(shortQuarter(quarter))
                        .font(CLType.mono(9))
                        .foregroundStyle(CLTone.muted)
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.75))
                    .foregroundStyle(CLTone.line.opacity(0.8))
                AxisValueLabel {
                    if let level = value.as(Double.self) {
                        Text(metric.format(level))
                            .font(CLType.mono(9))
                            .foregroundStyle(CLTone.muted)
                    }
                }
            }
        }
        .chartXSelection(value: $selectedQuarter)
        .frame(height: height)
        .accessibilityLabel("\(metric.name) by quarter")
        .overlay(alignment: .topLeading) {
            if let selectedSnapshot {
                CLSignalPill(title: "\(selectedSnapshot.period)  \(metric.format(selectedSnapshot[metric]))")
                    .allowsHitTesting(false)
            }
        }
    }

    private func shortQuarter(_ quarter: Int) -> String {
        guard let label = snapshots.first(where: { $0.quarter == quarter })?.period else {
            return "Q\(quarter + 1)"
        }
        return quarter == 0 ? "Open" : label.replacingOccurrences(of: " ", with: "")
    }

    private func axisAnchor(_ quarter: Int) -> UnitPoint {
        if quarter == xRange.lowerBound { return .topLeading }
        if quarter == xRange.upperBound { return .topTrailing }
        return .top
    }
}

struct CLChartKey: View {
    let title: String
    var tint = CLTone.accent
    var dashed = false

    var body: some View {
        HStack(spacing: 5) {
            CLKeyDash()
                .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: dashed ? [3, 3] : []))
                .frame(width: 14, height: 7)
                .accessibilityHidden(true)
            Text(title)
                .font(CLType.body(11))
                .foregroundStyle(CLTone.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct CLKeyDash: Shape {
    func path(in rect: CGRect) -> Path {
        Path { line in
            line.move(to: CGPoint(x: rect.minX + 1, y: rect.midY))
            line.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.midY))
        }
    }
}

struct CLWireGlobe: View {
    var body: some View {
        Canvas { context, size in
            let frame = CGRect(origin: .zero, size: size)
            let radius = min(size.width, size.height) * 0.375
            let center = CGPoint(x: frame.midX + 1, y: frame.midY - 1)
            let bounds = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

            context.fill(Path(ellipseIn: bounds.insetBy(dx: -12, dy: -12)),
                         with: .radialGradient(
                            .init(colors: [CLTone.accent.opacity(0.23), CLTone.accent.opacity(0)]),
                            center: center,
                            startRadius: 4,
                            endRadius: radius + 16
                         ))

            let orbitalBounds = bounds.insetBy(dx: -8, dy: -8)
            context.stroke(Path(ellipseIn: orbitalBounds), with: .color(CLTone.accent.opacity(0.20)),
                           style: StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
            context.stroke(Path(ellipseIn: bounds), with: .color(CLTone.accent.opacity(0.76)), lineWidth: 0.85)

            for latitude in [-1.12, -0.75, -0.38, 0, 0.38, 0.75, 1.12] {
                let path = gridLine(center: center, radius: radius) { value in
                    project(latitude: latitude, longitude: value)
                }
                context.stroke(path, with: .color(CLTone.accent.opacity(0.36)), lineWidth: 0.63)
            }
            for longitude in stride(from: -.pi, through: Double.pi, by: .pi / 9) {
                let path = gridLine(center: center, radius: radius, limits: (-.pi / 2)...(.pi / 2)) { value in
                    project(latitude: value, longitude: longitude)
                }
                context.stroke(path, with: .color(CLTone.accent.opacity(0.31)), lineWidth: 0.62)
            }
            let route = gridLine(center: center, radius: radius, limits: -0.98...1.18) { value in
                project(latitude: 0.26 + 0.27 * cos(value * 1.65), longitude: value)
            }
            context.stroke(route, with: .color(CLTone.accent.opacity(0.90)),
                           style: StrokeStyle(lineWidth: 1.10, lineCap: .round, dash: [2.4, 2.15]))

            for (latitude, longitude) in [(0.23, -0.95), (0.50, -0.30), (0.32, 0.76), (-0.54, 0.36), (0.66, 0.42)] {
                let sample = project(latitude: latitude, longitude: longitude)
                let point = CGPoint(x: center.x + sample.x * radius, y: center.y + sample.y * radius)
                let halo = CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: halo), with: .color(CLTone.accent.opacity(0.18)))
                context.fill(Path(ellipseIn: halo.insetBy(dx: 2.2, dy: 2.2)), with: .color(CLTone.accent))
            }

            let north = CGPoint(x: center.x, y: orbitalBounds.minY - 1.5)
            let east = CGPoint(x: orbitalBounds.maxX + 1.5, y: center.y)
            context.stroke(cross(at: north), with: .color(CLTone.accent.opacity(0.68)), lineWidth: 0.7)
            context.stroke(cross(at: east), with: .color(CLTone.accent.opacity(0.68)), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func gridLine(
        center: CGPoint,
        radius: CGFloat,
        limits: ClosedRange<Double> = (-.pi)...(.pi),
        sample: (Double) -> (x: Double, y: Double, front: Bool)
    ) -> Path {
        var path = Path()
        var drawing = false
        for index in 0...108 {
            let ratio = Double(index) / 108
            let point = sample(limits.lowerBound + ratio * (limits.upperBound - limits.lowerBound))
            guard point.front else {
                drawing = false
                continue
            }
            let location = CGPoint(x: center.x + point.x * radius, y: center.y + point.y * radius)
            if drawing {
                path.addLine(to: location)
            } else {
                path.move(to: location)
            }
            drawing = true
        }
        return path
    }

    private func project(latitude: Double, longitude: Double) -> (x: Double, y: Double, front: Bool) {
        let azimuth = longitude + 0.18
        let x = cos(latitude) * sin(azimuth)
        let y = sin(latitude)
        let z = cos(latitude) * cos(azimuth)
        let pitch = 0.43
        let pitchedY = y * cos(pitch) - z * sin(pitch)
        let pitchedZ = y * sin(pitch) + z * cos(pitch)
        let rotation = -0.28
        return (
            x * cos(rotation) + pitchedY * sin(rotation),
            x * sin(rotation) - pitchedY * cos(rotation),
            pitchedZ >= 0
        )
    }

    private func cross(at center: CGPoint) -> Path {
        Path { path in
            path.move(to: CGPoint(x: center.x - 2, y: center.y))
            path.addLine(to: CGPoint(x: center.x + 2, y: center.y))
            path.move(to: CGPoint(x: center.x, y: center.y - 2))
            path.addLine(to: CGPoint(x: center.x, y: center.y + 2))
        }
    }
}
