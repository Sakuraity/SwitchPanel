import AppKit
import XCTest
@testable import SwitchPanel

@MainActor
final class PanelWindowTests: XCTestCase {
    func testClickInSettingsAfterPanelDismissalKeepsSettingsVisible() throws {
        let frame = NSRect(x: 100, y: 100, width: 420, height: 320)
        let panel = NSPanel(contentRect: frame.insetBy(dx: 70, dy: 0), styleMask: .titled, backing: .buffered, defer: false)
        let settings = NSWindow(contentRect: frame, styleMask: .titled, backing: .buffered, defer: false)
        defer { settings.orderOut(nil); panel.orderOut(nil) }
        let monitor = ClickOutsideMonitor.MonitorView(frame: frame)
        panel.contentView = monitor
        panel.makeKeyAndOrderFront(nil)
        settings.makeKeyAndOrderFront(nil)
        PanelDismissal.dismissMenuBarPanel()
        XCTAssertFalse(panel.isVisible)
        let click = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 380, y: 40),
            modifierFlags: [], timestamp: 0, windowNumber: settings.windowNumber, context: nil,
            eventNumber: 1, clickCount: 1, pressure: 1))
        NSApp.sendEvent(click)
        XCTAssertTrue(settings.isVisible)
    }

    func testReloadRetainsOtherSwitchStates() throws {
        let suite = "PanelWindowTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PreferencesStore(defaults: defaults)
        let model = PanelViewModel()
        model.reloadToggleList(store: store)
        let row = try XCTUnwrap(model.rows.first { $0.id == .keepAwake })
        row.snapshot = ToggleSnapshot(isOn: true, errorMessage: nil)
        row.isBusy = true
        store.setHidden(.darkMode, hidden: true)
        model.reloadToggleList(store: store)
        XCTAssertFalse(model.rows.contains { $0.id == .darkMode })
        XCTAssertEqual(model.rows.filter { $0.snapshot.isOn == true }.map(\.id), [.keepAwake])
        XCTAssertEqual(model.rows.filter(\.isBusy).map(\.id), [.keepAwake])
    }
}
