import SwiftUI

struct CLWindow: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var booted = false

    var body: some View {
        @Bindable var desk = desk
        ZStack {
            CLBackdrop()
            if !booted {
                CLLaunchSequence()
                    .transition(.opacity)
                    .zIndex(2)
            } else if !desk.didOnboard {
                CLTour {
                    desk.finishTour()
                }
                .transition(.opacity)
                .zIndex(1)
            } else {
                workspace
                    .transition(.opacity)
            }
        }
        .background(CLTone.ink.ignoresSafeArea())
        .tint(CLTone.accent)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: booted)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: desk.didOnboard)
        .task {
            do {
                try await Task.sleep(for: reduceMotion ? .milliseconds(500) : .milliseconds(1_320))
                booted = true
            } catch {}
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                desk.wire.resume()
            } else if phase == .background {
                desk.wire.suspend()
            }
        }
        .sheet(isPresented: $desk.showSettings, onDismiss: presentSettingsDestination) {
            CLSettingsSheet()
        }
        .sheet(isPresented: $desk.showResearch) {
            CLResearchLibrary()
        }
        .fullScreenCover(isPresented: $desk.replayTour) {
            CLTour {
                desk.replayTour = false
            }
        }
    }

    private func presentSettingsDestination() {
        switch desk.settingsDestination {
        case .research:
            desk.showResearch = true
        case .tour:
            desk.replayTour = true
        case nil:
            break
        }
        desk.settingsDestination = nil
    }

    private var workspace: some View {
        screen
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                CLDock()
            }
    }

    @ViewBuilder
    private var screen: some View {
        switch desk.tab {
        case .overview: CLDashboard()
        case .policy: CLPolicyLab()
        case .scenarios: CLScenarioWorkbench()
        case .reports: CLReportsScreen()
        }
    }
}

private struct CLDock: View {
    @Environment(CLDesk.self) private var desk

    var body: some View {
        HStack(spacing: 0) {
            ForEach(CLTab.allCases) { tab in
                destination(tab)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 7)
        .padding(.bottom, 2)
        .background {
            Rectangle()
                .fill(CLTone.ink.opacity(0.94))
                .background(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(CLTone.line)
                .frame(height: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Main navigation")
    }

    private func destination(_ tab: CLTab) -> some View {
        let active = desk.tab == tab

        return Button {
            desk.select(tab)
        } label: {
            VStack(spacing: 5) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 17, weight: active ? .semibold : .regular))
                Text(tab.label)
                    .font(CLType.strong(12))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(active ? CLTone.accent : CLTone.muted)
            .frame(maxWidth: .infinity, minHeight: 47)
            .overlay(alignment: .top) {
                if active {
                    Rectangle()
                        .fill(CLTone.accent)
                        .frame(width: 19, height: 2)
                        .offset(y: -7)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isSelected] : [])
        .accessibilityIdentifier("tab-\(tab.rawValue)")
    }
}

struct CLDismissButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    init(_ title: String = "Close", icon: String = "xmark", action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(CLTone.text)
                .frame(width: 44, height: 44)
                .background(CLTone.surface)
                .overlay {
                    Rectangle().strokeBorder(CLTone.line)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct CLActionButton: View {
    let title: String
    let icon: String
    var emphasized = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                    .font(CLType.strong(18))
                Spacer(minLength: 4)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(emphasized ? CLTone.ink : CLTone.text)
            .padding(.horizontal, 17)
            .frame(minHeight: 54)
            .background(emphasized ? CLTone.accent : CLTone.surface)
            .overlay {
                Rectangle().strokeBorder(emphasized ? CLTone.accent : CLTone.line)
            }
        }
        .buttonStyle(.plain)
    }
}

struct CLBriefHeader: View {
    let eyebrow: String
    let title: String
    var summary: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(CLType.mono(10))
                .tracking(1.7)
                .foregroundStyle(CLTone.accent)
            Text(title)
                .font(CLType.display(48))
                .tracking(-1.3)
                .foregroundStyle(CLTone.text)
                .accessibilityAddTraits(.isHeader)
            if let summary {
                Text(summary)
                    .font(CLType.body(16))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CLGlassBox<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .background {
                Rectangle()
                    .fill(CLTone.surface.opacity(0.87))
                    .background(.ultraThinMaterial)
            }
            .overlay {
                Rectangle().strokeBorder(CLTone.line)
                    .allowsHitTesting(false)
            }
    }
}
