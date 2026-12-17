import SwiftUI

struct CLLampField: View {
    let levels: [Double]
    var accent: Color = CLTone.accent

    var body: some View {
        Canvas { context, size in
            let cell = max(15, size.width / 17)
            var grid = Path()
            for x in stride(from: cell, to: size.width, by: cell) {
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: cell, to: size.height, by: cell) {
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(grid, with: .color(CLTone.line.opacity(0.7)), lineWidth: 0.6)
            let points = coordinates(for: size)
            guard let first = points.first, let last = points.last else { return }
            var trace = Path()
            trace.move(to: first)
            trace.addLines(points)
            var area = trace
            area.addLine(to: CGPoint(x: last.x, y: size.height))
            area.addLine(to: CGPoint(x: first.x, y: size.height))
            area.closeSubpath()
            context.fill(area, with: .linearGradient(
                Gradient(colors: [accent.opacity(0.26), accent.opacity(0.015)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(trace, with: .color(accent), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            for point in points.dropFirst().dropLast() {
                let mark = CGRect(x: point.x - 1.5, y: point.y - 1.5, width: 3, height: 3)
                context.fill(Path(mark), with: .color(accent))
            }
            let halo = CGRect(x: last.x - 7, y: last.y - 7, width: 14, height: 14)
            let mark = halo.insetBy(dx: 4, dy: 4)
            context.stroke(Path(halo), with: .color(accent.opacity(0.5)), lineWidth: 1)
            context.fill(Path(mark), with: .color(accent))
        }
        .accessibilityHidden(true)
    }

    private func coordinates(for size: CGSize) -> [CGPoint] {
        let span = max(1, levels.count - 1)
        return levels.enumerated().map { index, level in
            CGPoint(
                x: 10 + Double(index) / Double(span) * max(0, size.width - 22),
                y: (1 - level) * max(0, size.height - 30) + 15
            )
        }
    }
}

struct CLLaunchSequence: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            CLLampField(levels: [0.18, 0.19, 0.32, 0.30, 0.43, 0.36, 0.54, 0.51, 0.61, 0.56, 0.77])
                .frame(width: 180, height: 92)
                .mask {
                    LinearGradient(colors: [.white.opacity(0.1), .white], startPoint: .leading, endPoint: .trailing)
                }
                .padding(.bottom, 8)
            Text("CRISISLAB")
                .font(CLType.display(62))
                .tracking(-1.5)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(CLTone.text)
                .accessibilityAddTraits(.isHeader)
            Text("ECONOMIC SIMULATOR")
                .font(CLType.mono(10))
                .tracking(3)
                .foregroundStyle(CLTone.accent)
                .padding(.top, 5)
            Spacer()
            loading
                .padding(.bottom, 29)
        }
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CLTone.ink.ignoresSafeArea())
        .accessibilityElement(children: .combine)
    }

    private var loading: some View {
        VStack(spacing: 12) {
            TimelineView(.animation(minimumInterval: 0.06, paused: reduceMotion)) { timeline in
                let beat = Int(timeline.date.timeIntervalSinceReferenceDate * 12) % 18
                HStack(spacing: 3) {
                    ForEach(0..<18) { index in
                        Rectangle()
                            .fill(CLTone.accent.opacity(brightness(index, beat: beat)))
                            .frame(width: 5, height: 9)
                    }
                }
                .accessibilityHidden(true)
            }
            Text("Initializing simulation")
                .font(CLType.mono(10))
                .foregroundStyle(CLTone.muted)
        }
    }

    private func brightness(_ index: Int, beat: Int) -> Double {
        if reduceMotion { return index < 8 ? 0.8 : 0.15 }
        let distance = (beat - index + 18) % 18
        return distance < 6 ? 1 - Double(distance) * 0.13 : 0.14
    }
}

private struct CLTourChapter: Identifiable {
    let id: String
    let field: String
    let title: String
    let summary: String
    let icon: String
    let series: [Double]

    static let pages = [
        Self(
            id: "economy",
            field: "Macro overview",
            title: "Run an entire economy.",
            summary: "Take charge of a fictional country. Read the dashboard before you decide where the economy should go next.",
            icon: "waveform.path",
            series: [0.22, 0.26, 0.40, 0.35, 0.46, 0.49, 0.43, 0.59, 0.58, 0.68, 0.72, 0.76]
        ),
        Self(
            id: "policy",
            field: "Policy lab",
            title: "Set policy. See what follows.",
            summary: "Adjust rates, taxes, spending, production, imports and exports. Compare forecasts, then advance one quarter to see the result.",
            icon: "slider.horizontal.3",
            series: [0.30, 0.34, 0.34, 0.53, 0.55, 0.46, 0.47, 0.55, 0.65, 0.60, 0.68, 0.79]
        ),
        Self(
            id: "crises",
            field: "Crisis scenarios",
            title: "Make the call under pressure.",
            summary: "Manage a recession, energy shock or currency run. Track your objectives and review every decision in Reports.",
            icon: "bolt",
            series: [0.67, 0.63, 0.61, 0.54, 0.27, 0.17, 0.18, 0.28, 0.34, 0.51, 0.59, 0.61]
        )
    ]
}

struct CLTour: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    let finish: () -> Void

    private var lastPage: Bool { page == CLTourChapter.pages.count - 1 }

    var body: some View {
        VStack(spacing: 16) {
            masthead
                .padding(.horizontal, 22)
            TabView(selection: $page) {
                ForEach(Array(CLTourChapter.pages.enumerated()), id: \.element.id) { index, chapter in
                    ScrollView {
                        slide(chapter)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 8)
                    }
                    .scrollIndicators(.hidden)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            footer
                .padding(.horizontal, 22)
        }
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background {
            CLBackdrop()
            CLTone.ink.opacity(0.22).ignoresSafeArea()
        }
    }

    private var masthead: some View {
        HStack {
            if page > 0 {
                CLDismissButton("Previous page", icon: "arrow.left") {
                    move(to: page - 1)
                }
            }
            Text("CRISISLAB")
                .font(CLType.display(25))
                .tracking(0.6)
                .foregroundStyle(CLTone.text)
            Spacer()
            Button(action: finish) {
                Text("Skip")
                    .font(CLType.strong(16))
                    .foregroundStyle(CLTone.accent)
                    .frame(minWidth: 46, minHeight: 44, alignment: .trailing)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("tour-skip")
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 4) {
                ForEach(CLTourChapter.pages.indices, id: \.self) { index in
                    Button {
                        move(to: index)
                    } label: {
                        Rectangle()
                            .fill(index == page ? CLTone.accent : CLTone.line)
                            .frame(height: 3)
                            .frame(minHeight: 22)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Page \(index + 1)")
                    .accessibilityAddTraits(index == page ? [.isSelected] : [])
                }
            }
            CLActionButton(title: lastPage ? "Enter CrisisLab" : "Continue", icon: "arrow.right") {
                if lastPage {
                    finish()
                } else {
                    move(to: page + 1)
                }
            }
            .accessibilityIdentifier("tour-continue")
        }
    }

    private func slide(_ chapter: CLTourChapter) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            CLBriefHeader(eyebrow: chapter.field, title: chapter.title, summary: chapter.summary)
            CLGlassBox {
                VStack(spacing: 0) {
                    HStack {
                        Image(systemName: chapter.icon)
                            .font(.system(size: 16, weight: .semibold))
                        Text(chapter.field.uppercased())
                            .font(CLType.mono(10))
                            .tracking(1.3)
                        Spacer()
                    }
                    .foregroundStyle(CLTone.accent)
                    .padding(14)
                    Rectangle().fill(CLTone.line).frame(height: 1)
                    CLLampField(levels: chapter.series)
                        .frame(height: 156)
                        .clipped()
                }
            }
        }
        .padding(.top, 32)
    }

    private func move(to index: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            page = index
        }
    }
}
