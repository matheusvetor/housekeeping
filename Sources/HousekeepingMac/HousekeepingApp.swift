import HousekeepingCore
import SwiftUI

@main
struct HousekeepingApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(model: model)
        } label: {
            // Template symbol: follows light, dark and the menu bar tint.
            Image(systemName: "internaldrive")
                .symbolEffect(.pulse, isActive: model.isScanning)
                .accessibilityLabel("Housekeeping")
        }
        .menuBarExtraStyle(.window)

        Window("Housekeeping", id: MainWindow.id) {
            MainWindow(model: model)
                .showsInDock()
        }
        .defaultSize(width: 960, height: 640)

        Settings {
            SettingsView(model: model)
                .showsInDock()
        }
    }
}
