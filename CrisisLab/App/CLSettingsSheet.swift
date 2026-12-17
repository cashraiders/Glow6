import StoreKit
import SwiftUI

struct CLSettingsSheet: View {
    @Environment(CLDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @State private var confirmReset = false

    var body: some View {
        @Bindable var desk = desk
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    CLBriefHeader(eyebrow: "CrisisLab", title: "Settings")
                    CLDismissButton { dismiss() }
                }
                section("PREFERENCES") {
                    CLGlassBox {
                        Toggle(isOn: $desk.haptics) {
                            settingLabel("Haptic feedback", icon: "waveform.path")
                        }
                        .tint(CLTone.accent)
                        .padding(.horizontal, 15)
                        .frame(minHeight: 55)
                    }
                }
                section("MARKET WIRE") {
                    wirePanel
                }
                section("APP") {
                    CLGlassBox {
                        VStack(spacing: 0) {
                            settingsButton("Rate App", icon: "star") {
                                requestReview()
                            }
                            .accessibilityIdentifier("rate-app")
                            separator
                            Link(destination: CLStaticLinks.privacy) {
                                rowLabel("Privacy Policy", icon: "lock.shield", tail: "arrow.up.right")
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Opens in your browser")
                            separator
                            settingsButton("Replay Onboarding", icon: "rectangle.stack") {
                                desk.settingsDestination = .tour
                                dismiss()
                            }
                            separator
                            settingsButton("Research Library", icon: "books.vertical") {
                                desk.settingsDestination = .research
                                dismiss()
                            }
                        }
                    }
                }
                section("LOCAL DATA") {
                    CLGlassBox {
                        settingsButton("Reset All Progress", icon: "trash", color: CLTone.negative) {
                            confirmReset = true
                        }
                    }
                    if let issue = desk.saveIssue {
                        Text(issue)
                            .font(CLType.strong(14))
                            .foregroundStyle(CLTone.warning)
                    }
                }
                Text("CRISISLAB / \(version)")
                    .font(CLType.mono(10))
                    .tracking(1.3)
                    .foregroundStyle(CLTone.muted)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
        .background { CLBackdrop() }
        .background(CLTone.ink.ignoresSafeArea())
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset All Progress", role: .destructive) {
                desk.resetData()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Deletes this simulation, archived runs and research progress from this device.")
        }
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var separator: some View {
        Rectangle().fill(CLTone.line).frame(height: 1)
    }

    private var wirePanel: some View {
        CLGlassBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    settingLabel(desk.wireStatus.label, icon: "dot.radiowaves.left.and.right")
                    Spacer()
                    Circle()
                        .fill(desk.wireStatus == .live ? CLTone.accent : CLTone.muted)
                        .frame(width: 8, height: 8)
                        .accessibilityHidden(true)
                }
                Text("The wire delivers market bulletins and assesses submitted quarters. A submission includes the scenario, quarter, growth and inflation.")
                    .font(CLType.body(15))
                    .foregroundStyle(CLTone.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    desk.reconnect()
                } label: {
                    Text("Reconnect")
                        .font(CLType.strong(15))
                        .foregroundStyle(CLTone.accent)
                        .frame(minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("reconnect-wire")
            }
            .padding(15)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(CLType.mono(11))
                .tracking(1.3)
                .foregroundStyle(CLTone.muted)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func settingLabel(_ title: String, icon: String, color: Color = CLTone.text) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color == CLTone.text ? CLTone.accent : color)
                .frame(width: 22)
                .accessibilityHidden(true)
            Text(title)
                .font(CLType.strong(17))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func rowLabel(_ title: String, icon: String, tail: String, color: Color = CLTone.text) -> some View {
        HStack {
            settingLabel(title, icon: icon, color: color)
            Spacer()
            Image(systemName: tail)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(CLTone.muted)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 9)
        .frame(minHeight: 53)
        .contentShape(Rectangle())
    }

    private func settingsButton(_ title: String, icon: String, color: Color = CLTone.text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabel(title, icon: icon, tail: "chevron.right", color: color)
        }
        .buttonStyle(.plain)
    }
}
