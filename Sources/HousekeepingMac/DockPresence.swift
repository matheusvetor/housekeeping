import AppKit
import SwiftUI

/// Housekeeping lives in the menu bar (`LSUIElement`). While its window is open,
/// it also shows in the Dock and in ⌘-Tab. Same approach as Tallo.
@MainActor
enum DockPresence {
    private static var openWindows = 0

    static func windowDidAppear() {
        openWindows += 1
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    static func windowDidDisappear() {
        openWindows = max(0, openWindows - 1)
        if openWindows == 0 {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

extension View {
    func showsInDock() -> some View {
        onAppear { DockPresence.windowDidAppear() }
            .onDisappear { DockPresence.windowDidDisappear() }
    }
}
