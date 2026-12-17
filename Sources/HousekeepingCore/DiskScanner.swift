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

    /// Scans every rule and returns findings sorted by size, largest first.
    /// An item found by more than one rule is kept once, for the rule listed first,
    /// so specific rules (e.g. Homebrew) go before broad ones (e.g. all caches).
    /// Rules run one after another, never in parallel: a slow scan is fine, a busy Mac is not.
    public func scan(rules: [Rule], ignoring ignore: IgnoreList = IgnoreList()) async -> [Finding] {
        var seen = Set<String>()
        return rules
            .filter(ignore.allows)
            .flatMap { scan(rule: $0, ignoring: ignore) }
            .filter { seen.insert($0.url.standardizedFileURL.path).inserted }
            .sorted { $0.bytes > $1.bytes }
    }

    public func scan(rule: Rule, ignoring ignore: IgnoreList = IgnoreList()) -> [Finding] {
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
                guard isRealDirectoryOrFile(target),
                      !ignore.items.contains(rule.id + ":" + target.path)
                else { continue }
                guard let measure = Self.measure(target, stopIfNewerThan: rule.minAge > 0 ? cutoff : nil),
                      measure.bytes > 0
                else { continue }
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
    /// nor descend into other volumes. Returns nil as soon as something newer than
    /// `cutoff` shows up: the item is in use, so the rest of its tree is not read.
    static func measure(_ url: URL, stopIfNewerThan cutoff: Date? = nil) -> (bytes: Int64, lastModified: Date?)? {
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

        func isRecent() -> Bool { cutoff.map { (newest ?? .distantPast) > $0 } ?? false }

        guard let rootValues = try? url.resourceValues(forKeys: keySet) else { return nil }
        add(rootValues)
        if isRecent() { return nil }
        guard rootValues.isDirectory == true else { return (total, newest) }

        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [],
            errorHandler: { _, _ in true }
        ) else { return (total, newest) }

        while !Task.isCancelled {
            // Drains the URLs each step creates, so memory stays flat on huge trees.
            let more: Bool = autoreleasepool {
                guard let child = enumerator.nextObject() as? URL else { return false }
                guard let values = try? child.resourceValues(forKeys: keySet),
                      values.isSymbolicLink != true
                else { return true }
                if values.isVolume == true {
                    enumerator.skipDescendants()
                    return true
                }
                add(values)
                return true
            }
            if !more { break }
            if isRecent() { return nil }
        }
        return (total, newest)
    }

    private func isRealDirectoryOrFile(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]) else { return false }
        return values.isSymbolicLink != true
    }
}
