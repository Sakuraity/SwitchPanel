import AppKit
import SwiftUI

@MainActor
enum PanelDismissal {
    static weak var panel: NSWindow?

    static func dismissMenuBarPanel() {
        panel?.orderOut(nil)
    }
}

struct ClickOutsideMonitor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        MonitorView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    final class MonitorView: NSView {
        private var globalMonitor: Any?
        private var localMonitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                PanelDismissal.panel = window
                startMonitoring()
            } else {
                stopMonitoring()
            }
        }

        func startMonitoring() {
            guard globalMonitor == nil else { return }
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                guard let panel = self?.window, panel.isVisible else { return }
                panel.orderOut(nil)
            }
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                if let panel = self?.window, panel.isVisible, event.window !== panel {
                    panel.orderOut(nil)
                }
                return event
            }
        }

        func stopMonitoring() {
            if let globalMonitor {
                NSEvent.removeMonitor(globalMonitor)
                self.globalMonitor = nil
            }
            if let localMonitor {
                NSEvent.removeMonitor(localMonitor)
                self.localMonitor = nil
            }
        }

        deinit {
            stopMonitoring()
        }
    }
}
