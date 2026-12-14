import Foundation
import SwiftUI

final class ToggleRowModel: ObservableObject, Identifiable {
    var id: ToggleID { toggle.id }
    let toggle: SystemToggle
    @Published var snapshot = ToggleSnapshot(isOn: nil, errorMessage: nil, isEnabled: false)
    @Published var isBusy = false
    fileprivate var revision = 0

    init(toggle: SystemToggle) {
        self.toggle = toggle
    }

    var isAction: Bool { toggle.kind == .action }
    var usesToggleControl: Bool { toggle.presentsAsToggleRow }
}

@MainActor
final class PanelViewModel: ObservableObject {
    @Published var rows: [ToggleRowModel] = []
    @Published var loginItem = LaunchAtLogin.shared

    private let registry = ToggleRegistry.shared

    func reloadToggleList(store: PreferencesStore = .shared) {
        let toggles = registry.orderedVisibleToggles(
            order: store.toggleOrder,
            hidden: store.hiddenToggleIDs
        )
        rows = toggles.map { toggle in
            rows.first { $0.id == toggle.id } ?? ToggleRowModel(toggle: toggle)
        }
    }

    func refreshAll() async {
        for row in rows where !row.isBusy {
            row.revision += 1
            let revision = row.revision
            let snapshot = await row.toggle.refresh()
            if row.revision == revision { row.snapshot = snapshot }
        }
        await MenuBarStatusModel.shared.refresh()
    }

    func performToggle(_ row: ToggleRowModel, turnOn: Bool) async {
        guard !row.isBusy, rows.contains(where: { $0 === row }) else { return }
        if row.id == .emptyTrash, !turnOn { return }

        row.revision += 1
        let previous = row.snapshot
        if row.id == .darkMode {
            AppearanceToggleTracer.markTap()
        }
        row.isBusy = true
        row.snapshot.errorMessage = nil

        let momentaryToggle = row.id == .emptyTrash
        let stateful = row.toggle.kind == .stateful || momentaryToggle

        if stateful {
            withAnimation(PanelMotion.toggleSpring) {
                row.snapshot = ToggleSnapshot(
                    isOn: momentaryToggle ? true : turnOn,
                    errorMessage: nil,
                    isEnabled: previous.isEnabled
                )
            }
        }
        if row.id == .darkMode, row.toggle.kind == .stateful {
            await MenuBarStatusModel.shared.refresh(darkModeOn: turnOn)
        }
        do {
            try await row.toggle.perform(turnOn: turnOn)
            if momentaryToggle {
                withAnimation(PanelMotion.toggleSpring) {
                    row.snapshot = ToggleSnapshot(isOn: false, errorMessage: nil)
                }
            }
        } catch {
            if momentaryToggle {
                withAnimation(PanelMotion.toggleSpring) {
                    row.snapshot = ToggleSnapshot(
                        isOn: false,
                        errorMessage: error.localizedDescription,
                        isEnabled: previous.isEnabled
                    )
                }
            } else {
                withAnimation(PanelMotion.toggleSpring) {
                    row.snapshot = previous
                    row.snapshot.errorMessage = error.localizedDescription
                }
                if row.id == .darkMode {
                    await MenuBarStatusModel.shared.refresh(darkModeOn: previous.isOn)
                }
            }
        }
        row.isBusy = false
        if row.id != .darkMode {
            await MenuBarStatusModel.shared.refresh()
        }
    }
}
