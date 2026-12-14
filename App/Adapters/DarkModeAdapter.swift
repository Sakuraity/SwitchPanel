import AppKit
import Foundation

final class DarkModeAdapter: SystemToggle {
    let id: ToggleID = .darkMode
    let kind: ToggleKind = .stateful

    func refresh() async -> ToggleSnapshot {
        if let on = SkyLightAppearance.currentIsDark() {
            return ToggleSnapshot(isOn: on, errorMessage: nil)
        }
        do {
            let on = try AppleScriptBridge.readDarkMode()
            return ToggleSnapshot(isOn: on, errorMessage: nil)
        } catch ToggleError.automationDenied {
            let on = SystemAppearance.currentIsDark()
            return ToggleSnapshot(
                isOn: on,
                errorMessage: ToggleError.automationDenied.localizedDescription
            )
        } catch {
            let on = SystemAppearance.currentIsDark()
            return ToggleSnapshot(isOn: on, errorMessage: error.localizedDescription)
        }
    }

    func perform(turnOn: Bool) async throws {
        if SkyLightAppearance.isAvailable {
            try SystemAppearance.setDarkMode(turnOn)
            return
        }
        try await Task.detached(priority: .userInitiated) {
            try SystemAppearance.setDarkMode(turnOn)
        }.value
    }
}
