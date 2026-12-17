import Foundation
import HousekeepingCore
import Observation

@Observable
@MainActor
final class AppModel {
    private(set) var findings: [Finding] = []
    private(set) var disk: DiskInfo?
    private(set) var lastScan: Date?
    private(set) var isScanning = false
    /// Category shown in the main window; the popover sets it to open a category there.
    var selectedRuleID: String?
    /// Rules skipped because they need Full Disk Access, which is not granted.
    private(set) var blockedRules: [Rule] = []

    let rules: [Rule]
    /// What the person chose to hide; saved on every change.
    private(set) var ignore: IgnoreList = {
        let data = UserDefaults.standard.data(forKey: SettingsKey.ignoreList)
        return data.flatMap { try? JSONDecoder().decode(IgnoreList.self, from: $0) } ?? IgnoreList()
    }() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(ignore), forKey: SettingsKey.ignoreList) }
    }
    private let scanner = DiskScanner()
    private var scanTask: Task<[Finding], Never>?
    @ObservationIgnored private var scheduler: ScanScheduler?

    init(rules: [Rule] = RuleCatalog.builtIn) {
        self.rules = rules
        start()
    }

    var recoverableBytes: Int64 { findings.reduce(0) { $0 + $1.bytes } }

    /// Findings grouped by rule, in catalog order, skipping rules with nothing found.
    var groups: [(rule: Rule, findings: [Finding], bytes: Int64)] {
        rules.compactMap { rule in
            let items = findings.filter { $0.ruleID == rule.id }
            guard !items.isEmpty else { return nil }
            return (rule, items, items.reduce(0) { $0 + $1.bytes })
        }
    }

    func rule(for finding: Finding) -> Rule? {
        rules.first { $0.id == finding.ruleID }
    }

    /// Moves the findings to the Trash and drops them from the list.
    /// Returns the ones that could not be moved.
    @discardableResult
    func moveToTrash(_ items: [Finding]) -> [Finding] {
        var failed: [Finding] = []
        for item in items {
            guard let rule = rule(for: item), (try? TrashMover.move(item, rule: rule)) != nil else {
                failed.append(item)
                continue
            }
            findings.removeAll { $0.id == item.id }
        }
        refreshDisk()
        return failed
    }

    private(set) var isEmptyingTrash = false

    /// Asks the Finder to empty the Trash, off the main thread. False when it did not.
    func emptyTrash() async -> Bool {
        isEmptyingTrash = true
        defer { isEmptyingTrash = false }
        let ok = await Task.detached(priority: .utility) { TrashMover.emptyTrash() }.value
        if ok { findings.removeAll { $0.ruleID == RuleCatalog.trash.id } }
        refreshDisk()
        return ok
    }

    /// Items removed so far / total, while a Docker removal runs.
    private(set) var dockerProgress: (done: Int, total: Int)?

    /// Removes the selected Docker items one by one, off the main thread, dropping each from
    /// the list as it goes. Returns the ones Docker refused (in use, or Docker not running).
    func dockerRemove(_ items: [Finding]) async -> [Finding] {
        var failed: [Finding] = []
        dockerProgress = (0, items.count)
        for (index, item) in items.enumerated() {
            if await Task.detached(priority: .utility, operation: { DockerProbe().remove(item) }).value {
                findings.removeAll { $0.id == item.id }
            } else {
                failed.append(item)
            }
            dockerProgress = (index + 1, items.count)
        }
        dockerProgress = nil
        refreshDisk()
        return failed
    }

    func refreshDisk() {
        disk = DiskInfo.current()
    }

    func ignore(_ items: [Finding]) {
        ignore.items.formUnion(items.map(\.id))
        findings.removeAll { !ignore.allows($0) }
    }

    func ignore(_ rule: Rule) {
        ignore.ruleIDs.insert(rule.id)
        findings.removeAll { !ignore.allows($0) }
        blockedRules.removeAll { $0.id == rule.id }
    }

    /// Undoing only takes effect on the next scan, which measures the item again.
    func setIgnored(_ ignored: Bool, rule: Rule) {
        if ignored { ignore(rule) } else { ignore.ruleIDs.remove(rule.id) }
    }

    func unignore(item id: String) {
        ignore.items.remove(id)
    }

    private func start() {
        restartScheduler()
        Task { await scan() }
    }

    /// Applies the interval from Settings right away.
    func restartScheduler() {
        scheduler?.stop()
        let scheduler = ScanScheduler(interval: SettingsKey.scanInterval) { [weak self] in
            // Manual scans always run; the periodic one waits for power unless allowed.
            if ScanScheduler.isOnBattery, !UserDefaults.standard.bool(forKey: SettingsKey.scanOnBattery) { return }
            await self?.scan()
        }
        self.scheduler = scheduler
        scheduler.start()
    }

    /// Runs one scan; a new call replaces a scan in progress.
    func scan() async {
        scanTask?.cancel()
        isScanning = true
        refreshDisk()
        // Checked on every scan: the person may have granted access since the last one.
        let hasAccess = FullDiskAccess.isGranted()
        let active = rules.filter(ignore.allows)
        let allowed = active.filter { !$0.requiresFullDiskAccess || hasAccess }
        blockedRules = active.filter { $0.requiresFullDiskAccess && !hasAccess }
        let scanner = scanner
        let ignore = ignore
        let task = Task.detached(priority: .background) {
            await scanner.scan(rules: allowed, ignoring: ignore) + DockerProbe().findings().filter(ignore.allows)
        }
        scanTask = task
        let result = await task.value
        // A newer scan replaced this one; let it publish its own result.
        guard scanTask == task, !task.isCancelled else { return }
        findings = result
        lastScan = Date()
        refreshDisk()
        isScanning = false
        scanTask = nil
    }
}
