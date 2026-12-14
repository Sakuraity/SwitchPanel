import AppKit
import SwiftUI

struct SettingsButton: View {
    @Environment(\.self) private var environment

    var body: some View {
        Button("设置…") {
            PanelDismissal.dismissMenuBarPanel()
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                if #available(macOS 14.0, *) {
                    environment.openSettings()
                } else {
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                }
            }
        }
    }
}
