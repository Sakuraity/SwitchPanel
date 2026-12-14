import AppKit
import SwiftUI

@main
struct SwitchPanelApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var menuBarStatus = MenuBarStatusModel.shared
    @ObservedObject private var clock = PomodoroClock.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel()
        } label: {
            if clock.session.phase == .idle {
                Image(nsImage: MenuBarIcon.statusImage(emphasizeChecked: menuBarStatus.emphasizeChecked))
                    .accessibilityLabel("Switch Panel")
            } else {
                let harvested = clock.session.phase == .harvest
                let golden = harvested && clock.session.history.last?.golden == true
                Image.pixelArt(golden ? "Golden" : clock.session.phase == .rest ? "Shades" : "Tomato")
                    .accessibilityLabel("番茄钟")
                if harvested {
                    Text("+1")
                } else if clock.session.showTime {
                    Text((clock.session.paused ? "Ⅱ " : "") + clock.time).monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = ToggleRegistry.shared
        if let keepAwake = ToggleRegistry.shared.toggles[.keepAwake] as? KeepAwakeAdapter {
            keepAwake.restoreOnLaunch()
        }
        Task { await MenuBarStatusModel.shared.refresh() }
        Task.detached(priority: .utility) {
            AppleScriptBridge.warmUpIfAutomationAllowed()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        PomodoroClock.shared.applyFocus(false)
        AdminAuthorization.shared.invalidate()
    }
}
