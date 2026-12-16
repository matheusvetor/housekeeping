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
    /// Rules skipped because they need Full Disk Access, which is not granted.
    private(set) var blockedRules: [Rule] = []

    let rules: [Rule]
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

    private func start() {
        let scheduler = ScanScheduler { [weak self] in
            await self?.scan()
        }
        self.scheduler = scheduler
        scheduler.start()
        Task { await scan() }
    }

    /// Runs one scan; a new call replaces a scan in progress.
    func scan() async {
        scanTask?.cancel()
        isScanning = true
        disk = DiskInfo.current()
        // Checked on every scan: the person may have granted access since the last one.
        let hasAccess = FullDiskAccess.isGranted()
        let allowed = rules.filter { !$0.requiresFullDiskAccess || hasAccess }
        blockedRules = rules.filter { $0.requiresFullDiskAccess && !hasAccess }
        let scanner = scanner
        let task = Task.detached(priority: .background) {
            await scanner.scan(rules: allowed) + DockerProbe().findings()
        }
        scanTask = task
        let result = await task.value
        // A newer scan replaced this one; let it publish its own result.
        guard scanTask == task, !task.isCancelled else { return }
        findings = result
        lastScan = Date()
        disk = DiskInfo.current()
        isScanning = false
        scanTask = nil
    }
}
