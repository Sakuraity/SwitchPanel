import AppKit
import SwiftUI

@main
struct SwitchPanelApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var menuBarStatus = MenuBarStatusModel.shared
    @ObservedObject private var clock = PomodoroClock.shared
    @ObservedObject private var outings = IslandStore.shared
    @AppStorage(AppLanguage.key) private var language = AppLanguage.system

    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel()
                .environment(\.locale, language.locale)
                .id(language)
        } label: {
            if let trip = outings.island.trip {
                Image.art(trip.catchOfDay.map { "PondFish\($0.rawValue)" } ?? "Shades").interpolation(.none)
                    .accessibilityLabel(trip.route == nil ? Text("钓鱼") : Text("兜风"))
                if trip.finished {
                    Text("+1")
                } else if clock.session.showTime {
                    Text((trip.running ? "" : "Ⅱ ") + trip.time(at: outings.now)).monospacedDigit()
                }
            } else if clock.session.phase == .idle || outings.island.mode != .focus {
                Image(nsImage: MenuBarIcon.statusImage(emphasizeChecked: menuBarStatus.emphasizeChecked))
                    .accessibilityLabel("Switch Panel")
            } else {
                let harvested = clock.session.phase == .harvest
                let golden = harvested && clock.session.history.last?.golden == true
                Image.art(golden ? "Golden" : clock.session.phase == .rest ? "Shades" : "Tomato").interpolation(.none)
                    .accessibilityLabel(AppLanguage.text("番茄钟"))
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
        _ = WeatherStore.shared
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
