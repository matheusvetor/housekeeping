import Foundation

/// Read-only scanner. It never changes the file system.
public struct DiskScanner: Sendable {
    public let home: URL
    public let now: @Sendable () -> Date

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.home = home
        self.now = now
    }

    /// Scans every rule in parallel and returns findings sorted by size, largest first.
    /// An item found by more than one rule is kept once, for the rule listed first,
    /// so specific rules (e.g. Homebrew) go before broad ones (e.g. all caches).
    public func scan(rules: [Rule]) async -> [Finding] {
        let all = await withTaskGroup(of: [Finding].self) { group in
            for rule in rules {
                group.addTask(priority: .utility) { self.scan(rule: rule) }
            }
            var all: [Finding] = []
            for await findings in group { all += findings }
            return all
        }
        let order = Dictionary(uniqueKeysWithValues: rules.enumerated().map { ($1.id, $0) })
        var seen = Set<String>()
        return all
            .sorted { order[$0.ruleID, default: 0] < order[$1.ruleID, default: 0] }
            .filter { seen.insert($0.url.standardizedFileURL.path).inserted }
            .sorted { $0.bytes > $1.bytes }
    }

    public func scan(rule: Rule) -> [Finding] {
        let fm = FileManager.default
        let cutoff = now().addingTimeInterval(-rule.minAge)
        var findings: [Finding] = []

        for root in rule.resolvedPaths(home: home) {
            guard !Task.isCancelled, isRealDirectoryOrFile(root) else { continue }

            let targets: [URL]
            switch rule.granularity {
            case .path:
                targets = [root]
            case .children:
                targets = (try? fm.contentsOfDirectory(
                    at: root,
                    includingPropertiesForKeys: [.isSymbolicLinkKey],
                    options: []
                )) ?? []
            }

            for target in targets {
                if Task.isCancelled { return findings }
                guard isRealDirectoryOrFile(target) else { continue }
                let measure = Self.measure(target)
                guard measure.bytes > 0 else { continue }
                if rule.minAge > 0, let modified = measure.lastModified, modified > cutoff { continue }
                findings.append(Finding(
                    ruleID: rule.id,
                    url: target,
                    bytes: measure.bytes,
                    lastModified: measure.lastModified
                ))
            }
        }
        return findings
    }

    /// Allocated size and newest modification date. Does not follow symbolic links
    /// nor descend into other volumes.
    static func measure(_ url: URL) -> (bytes: Int64, lastModified: Date?) {
        let keys: [URLResourceKey] = [
            .isSymbolicLinkKey, .isDirectoryKey, .isVolumeKey,
            .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .contentModificationDateKey,
        ]
        let keySet = Set(keys)

        var total: Int64 = 0
        var newest: Date?

        func add(_ values: URLResourceValues) {
            let size = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0
            total += Int64(size)
            if let date = values.contentModificationDate, date > (newest ?? .distantPast) {
                newest = date
            }
        }

        guard let rootValues = try? url.resourceValues(forKeys: keySet) else { return (0, nil) }
        add(rootValues)
        guard rootValues.isDirectory == true else { return (total, newest) }

        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [],
            errorHandler: { _, _ in true }
        ) else { return (total, newest) }

        for case let child as URL in enumerator {
            if Task.isCancelled { break }
            guard let values = try? child.resourceValues(forKeys: keySet) else { continue }
            if values.isSymbolicLink == true { continue }
            if values.isVolume == true {
                enumerator.skipDescendants()
                continue
            }
            add(values)
        }
        return (total, newest)
    }

    private func isRealDirectoryOrFile(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]) else { return false }
        return values.isSymbolicLink != true
    }
}
