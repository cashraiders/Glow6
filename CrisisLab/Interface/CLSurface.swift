import SwiftUI

enum CLTone {
    static let ink = Color(red: 0.045, green: 0.055, blue: 0.075)
    static let base = Color(red: 0.060, green: 0.073, blue: 0.095)
    static let surface = Color(red: 0.107, green: 0.132, blue: 0.169)
    static let lifted = Color(red: 0.145, green: 0.176, blue: 0.220)
    static let line = Color(red: 0.215, green: 0.266, blue: 0.324)
    static let accent = Color(red: 0.506, green: 0.796, blue: 1.0)
    static let text = Color(red: 0.933, green: 0.953, blue: 0.979)
    static let muted = Color(red: 0.648, green: 0.706, blue: 0.781)
    static let positive = Color(red: 0.482, green: 0.872, blue: 0.744)
    static let warning = Color(red: 1.0, green: 0.776, blue: 0.468)
    static let negative = Color(red: 1.0, green: 0.572, blue: 0.586)
}

struct CLBackdrop: View {
    var body: some View {
        ZStack {
            CLTone.base
            RadialGradient(
                colors: [CLTone.accent.opacity(0.13), CLTone.base.opacity(0)],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 560
            )
            .offset(y: -90)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct CLPanel<Content: View>: View {
    var tint: Color = CLTone.accent
    var padding: CGFloat = 15
    var radius: CGFloat = 11
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: radius)
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
            }
            .background {
                RoundedRectangle(cornerRadius: radius)
                    .fill(CLTone.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.11), tint.opacity(0.018), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(
                        LinearGradient(
                            colors: [tint.opacity(0.30), CLTone.line.opacity(0.72), CLTone.line.opacity(0.48)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
            }
    }
}

struct CLPageHeading: View {
    let section: String
    let title: String
    var subtitle: String?
    var size: CGFloat = 43

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            CLKicker(text: section)
            Text(title)
                .font(CLType.display(size))
                .tracking(-size * 0.052)
                .foregroundStyle(CLTone.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(CLType.body(15))
                    .foregroundStyle(CLTone.muted)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CLKicker: View {
    let text: String
    var tint: Color = CLTone.accent

    var body: some View {
        Text(text.uppercased())
            .font(CLType.mono(10))
            .tracking(1.45)
            .foregroundStyle(tint)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct CLSectionHeading: View {
    let title: String
    var caption: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(CLType.display(23))
                .tracking(-0.65)
                .foregroundStyle(CLTone.text)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let caption {
                CLKicker(text: caption, tint: CLTone.muted)
                    .multilineTextAlignment(.trailing)
            }
        }
    }
}

struct CLSignalPill: View {
    let title: String
    var tint: Color = CLTone.accent
    var dot: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            if dot {
                Circle()
                    .fill(tint)
                    .frame(width: 5, height: 5)
                    .accessibilityHidden(true)
            }
            Text(title.uppercased())
                .font(CLType.mono(10))
                .tracking(0.45)
                .fixedSize()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(tint.opacity(0.105), in: .rect(cornerRadius: 4))
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(tint.opacity(0.24), lineWidth: 1)
        }
    }
}

struct CLControl: View {
    let title: String
    var symbol: String? = nil
    var primary = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(CLType.strong(16))
                    .fixedSize(horizontal: false, vertical: true)
                if let symbol {
                    Spacer(minLength: 5)
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .frame(minHeight: 49)
        }
        .buttonStyle(CLPlateStyle(primary: primary))
    }
}

struct CLPlateStyle: ButtonStyle {
    var primary = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(primary ? CLTone.ink : CLTone.text)
            .background(primary ? CLTone.accent : CLTone.lifted, in: .rect(cornerRadius: 7))
            .overlay {
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(primary ? .white.opacity(0.30) : CLTone.line, lineWidth: 1)
            }
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.13), value: configuration.isPressed)
    }
}

struct CLGlyphButton: View {
    let symbol: String
    let label: String
    var tint = CLTone.text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(CLTone.lifted.opacity(0.62), in: .rect(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(CLTone.line, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct CLTechnicalDivider: View {
    var body: some View {
        Rectangle()
            .fill(CLTone.line.opacity(0.66))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

struct CLSheetFrame<Content: View>: View {
    let section: String
    let name: String
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 12) {
                    CLPageHeading(section: section, title: name, size: 37)
                    CLGlyphButton(symbol: "xmark", label: "Close") { dismiss() }
                }
                content
            }
            .padding(22)
            .padding(.top, 12)
        }
        .background(CLTone.base)
        .presentationDragIndicator(.visible)
        .presentationBackground(CLTone.base)
    }
}

struct CLCaptionRow: View {
    let symbol: String
    let title: String
    let detail: String
    var tint: Color = CLTone.accent

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 25, height: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(CLType.strong(15))
                    .foregroundStyle(CLTone.text)
                Text(detail)
                    .font(CLType.body(13))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct CLMeter: View {
    let progress: Double
    var tint: Color = CLTone.accent

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle().fill(CLTone.line.opacity(0.75))
                Rectangle()
                    .fill(tint)
                    .frame(width: proxy.size.width * min(1, max(progress, 0)))
            }
        }
        .frame(height: 4)
        .clipped()
        .accessibilityHidden(true)
    }
}

struct CLMicroPlot: View {
    let values: [Double]
    var tint = CLTone.accent

    var body: some View {
        Canvas { context, size in
            let samples = values.isEmpty ? [0, 0] : values
            let minimum = samples.min() ?? 0
            let range = max((samples.max() ?? 0) - minimum, 0.01)
            let spacing = size.width / Double(max(samples.count - 1, 1))
            var line = Path()
            var area = Path()
            let points = samples.enumerated().map { index, value in
                CGPoint(
                    x: Double(index) * spacing,
                    y: size.height * (0.90 - 0.77 * ((value - minimum) / range))
                )
            }
            if let first = points.first, let last = points.last {
                line.move(to: first)
                area.move(to: CGPoint(x: first.x, y: size.height))
                for point in points {
                    area.addLine(to: point)
                    line.addLine(to: point)
                }
                area.addLine(to: CGPoint(x: last.x, y: size.height))
                area.closeSubpath()
                context.fill(area, with: .linearGradient(.init(colors: [tint.opacity(0.34), tint.opacity(0)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                if points.count == 1 {
                    let mark = CGRect(x: size.width - 4, y: size.height / 2 - 2, width: 4, height: 4)
                    context.fill(Path(ellipseIn: mark), with: .color(tint))
                } else {
                    context.stroke(line, with: .color(tint), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

enum CLMetricStyle {
    static func changeTint(for metric: CLMetric, from previous: Double, to current: Double) -> Color {
        guard abs(current - previous) >= 0.05 else { return CLTone.muted }
        return tint(forImprovement: metric.isImprovement(from: previous, to: current))
    }

    static func tint(forImprovement improved: Bool) -> Color {
        improved ? CLTone.positive : CLTone.negative
    }

    static func arrow(for change: Double) -> String {
        if abs(change) < 0.05 { return "minus" }
        return change > 0 ? "arrow.up.right" : "arrow.down.right"
    }
}

extension CLPulse {
    var interfaceTint: Color {
        switch severity {
        case .calm: CLTone.positive
        case .watch: CLTone.warning
        case .stress: CLTone.negative
        }
    }

    var interfaceSymbol: String {
        switch severity {
        case .calm: "waveform.path"
        case .watch: "bell.badge"
        case .stress: "exclamationmark.triangle"
        }
    }
}

extension CLWireStatus {
    var interfaceTint: Color {
        switch self {
        case .connecting: CLTone.warning
        case .live: CLTone.positive
        case .offline: CLTone.muted
        }
    }
}
