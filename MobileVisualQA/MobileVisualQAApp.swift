import SwiftUI

@main
struct MobileVisualQAApp: App {
    var body: some Scene {
        WindowGroup {
            ComparisonWorkspaceView()
                .frame(minWidth: 980, minHeight: 680)
        }
        .windowStyle(.titleBar)
    }
}
