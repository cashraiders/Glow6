import SwiftUI

@main
struct CrisisLabApp: App {
    @State private var desk = CLDesk()

    var body: some Scene {
        WindowGroup {
            DraftGateShell(
                loader: CLLaunchSequence(),
                backendURL: CLStaticLinks.backend,
                privacyPolicyURL: CLStaticLinks.privacy
            ) {
                CLWindow()
                    .environment(desk)
            }
            .environment(\.locale, Locale(identifier: "en_US"))
            .preferredColorScheme(.dark)
        }
    }
}
