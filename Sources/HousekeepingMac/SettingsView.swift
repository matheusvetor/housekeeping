import HousekeepingCore
import ServiceManagement
import SwiftUI

/// UserDefaults keys shared by the settings screen and the model.
enum SettingsKey {
    static let ignoreList = "ignoreList"
    static let interval = "scanInterval"
    static let scanOnBattery = "scanOnBattery"

    static var scanInterval: TimeInterval {
        let value = UserDefaults.standard.double(forKey: interval)
        return value > 0 ? value : ScanScheduler.defaultInterval
    }
}

struct SettingsView: View {
    let model: AppModel

    var body: some View {
        TabView {
            GeneralSettings(model: model)
                .tabItem { Label("General", systemImage: "gearshape") }
            IgnoredSettings(model: model)
                .tabItem { Label("Ignored", systemImage: "eye.slash") }
        }
        .frame(width: 520, height: 420)
    }
}

private struct GeneralSettings: View {
    let model: AppModel
    @AppStorage(SettingsKey.interval) private var interval = ScanScheduler.defaultInterval
    @AppStorage(SettingsKey.scanOnBattery) private var scanOnBattery = false
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Picker("Scan every", selection: $interval) {
                Text("6 hours").tag(6.0 * 3600)
                Text("12 hours").tag(12.0 * 3600)
                Text("Day").tag(24.0 * 3600)
                Text("Week").tag(7.0 * 24 * 3600)
            }
            .onChange(of: interval) { model.restartScheduler() }
            Toggle("Scan on battery power", isOn: $scanOnBattery)
            Text("Scans use little energy, but by default they wait until the Mac is plugged in. Scan Now always runs.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Toggle("Open at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                        loginError = nil
                    } catch {
                        loginError = error.localizedDescription
                    }
                    launchAtLogin = SMAppService.mainApp.status == .enabled
                }
            if let loginError {
                Text(loginError).font(.caption).foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
    }
}

private struct IgnoredSettings: View {
    let model: AppModel

    var body: some View {
        Form {
            Section {
                ForEach(model.rules) { rule in
                    Toggle(isOn: Binding(
                        get: { model.ignore.allows(rule) },
                        set: { model.setIgnored(!$0, rule: rule) }
                    )) {
                        Label(rule.title, systemImage: rule.symbol)
                    }
                }
            } header: {
                Text("Categories")
            } footer: {
                Text("Turned-off categories are not scanned. Turning one back on shows it after the next scan.")
            }

            Section("Ignored items") {
                if model.ignore.items.isEmpty {
                    Text("Nothing ignored. Right-click an item in the Housekeeping window to ignore it.")
                        .foregroundStyle(.secondary)
                }
                ForEach(model.ignore.items.sorted(), id: \.self) { id in
                    IgnoredItemRow(model: model, id: id)
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct IgnoredItemRow: View {
    let model: AppModel
    let id: String

    var body: some View {
        // Finding.id is "ruleID:path"; rule ids never contain a colon.
        let parts = id.split(separator: ":", maxSplits: 1).map(String.init)
        let ruleTitle = model.rules.first { $0.id == parts.first }?.title ?? parts.first ?? ""
        let path = parts.count > 1 ? parts[1] : id
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text((path as NSString).lastPathComponent)
                Text(ruleTitle).font(.caption).foregroundStyle(.secondary)
            }
            .help(path)
            Spacer()
            Button("Show Again") { model.unignore(item: id) }
                .help("Shows the item after the next scan")
        }
    }
}
