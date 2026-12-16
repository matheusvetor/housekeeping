import Foundation

/// How confident we are that removing an item has no side effects.
public enum SafetyLevel: String, Sendable, Codable, CaseIterable, Comparable {
    /// Recreated automatically; the only cost is time or bandwidth.
    case safe
    /// Usually fine, but the person should take a look first.
    case review
    /// May hold data that cannot be recovered; never suggested in bulk.
    case caution

    private var order: Int {
        switch self {
        case .safe: 0
        case .review: 1
        case .caution: 2
        }
    }

    public static func < (lhs: SafetyLevel, rhs: SafetyLevel) -> Bool { lhs.order < rhs.order }
}

/// Where a rule's claim comes from. Every rule needs at least one.
public struct RuleSource: Sendable, Codable, Hashable {
    public let title: String
    public let url: URL

    public init(title: String, url: URL) {
        self.title = title
        self.url = url
    }
}

/// A description of something that can be removed. Rules only describe; nothing here deletes.
public struct Rule: Sendable, Codable, Hashable, Identifiable {
    public enum Granularity: String, Sendable, Codable {
        /// The path itself is one finding.
        case path
        /// Each direct child of the path is a separate finding (e.g. one per app cache).
        case children
    }

    public let id: String
    public let title: String
    /// SF Symbol name shown next to the category.
    public let symbol: String
    /// What happens if the person removes it ("the next build will be slower").
    public let sideEffect: String
    /// Paths that may start with `~`.
    public let paths: [String]
    public let granularity: Granularity
    /// Only items whose newest content is older than this are reported.
    public let minAge: TimeInterval
    public let safety: SafetyLevel
    /// Official command that cleans this, when one exists. Shown to copy, never run.
    public let suggestedCommand: String?
    public let requiresFullDiskAccess: Bool
    public let sources: [RuleSource]
    /// Day the sources were last read (yyyy-MM-dd).
    public let checkedOn: String

    public init(
        id: String,
        title: String,
        symbol: String,
        sideEffect: String,
        paths: [String],
        granularity: Granularity,
        minAge: TimeInterval = 0,
        safety: SafetyLevel,
        suggestedCommand: String? = nil,
        requiresFullDiskAccess: Bool = false,
        sources: [RuleSource],
        checkedOn: String
    ) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.sideEffect = sideEffect
        self.paths = paths
        self.granularity = granularity
        self.minAge = minAge
        self.safety = safety
        self.suggestedCommand = suggestedCommand
        self.requiresFullDiskAccess = requiresFullDiskAccess
        self.sources = sources
        self.checkedOn = checkedOn
    }

    /// Expands `~` against the given home directory.
    public func resolvedPaths(home: URL) -> [URL] {
        paths.map { path in
            if path == "~" { return home }
            if path.hasPrefix("~/") {
                return home.appending(path: String(path.dropFirst(2)), directoryHint: .isDirectory)
            }
            return URL(filePath: path, directoryHint: .isDirectory)
        }
    }
}

/// One item that a rule says can be removed.
public struct Finding: Sendable, Hashable, Identifiable {
    public var id: String { ruleID + ":" + url.path }
    public let ruleID: String
    public let url: URL
    /// Shown instead of the file name when the item is not a single file (e.g. Docker).
    public let label: String?
    /// Allocated size on disk, in bytes.
    public let bytes: Int64
    /// Newest modification date found inside the item.
    public let lastModified: Date?

    public init(ruleID: String, url: URL, label: String? = nil, bytes: Int64, lastModified: Date?) {
        self.ruleID = ruleID
        self.url = url
        self.label = label
        self.bytes = bytes
        self.lastModified = lastModified
    }
}
