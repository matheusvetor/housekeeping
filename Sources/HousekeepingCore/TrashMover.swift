import Foundation

public extension Rule {
    /// Items macOS or a tool recreates, plus old Downloads (the person's own files, so the UI warns).
    /// Never other `caution` rules (iOS backups), never rules without paths (Docker: `DockerProbe.prune`),
    /// never the Trash itself.
    var allowsMoveToTrash: Bool {
        (safety != .caution || id == RuleCatalog.oldDownloads.id) && !paths.isEmpty && id != RuleCatalog.trash.id
    }
}

/// The one place the app changes the file system: it moves an item to the Trash,
/// where the person can put it back. Nothing is ever deleted directly.
public enum TrashMover {
    public enum Failure: Error, Equatable {
        case notAllowed
        case outsideRule
    }

    /// Moves a finding to the Trash after checking it still belongs to its rule's folders.
    @discardableResult
    public static func move(
        _ finding: Finding,
        rule: Rule,
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) throws -> URL? {
        guard rule.allowsMoveToTrash, rule.id == finding.ruleID else { throw Failure.notAllowed }
        let path = finding.url.standardizedFileURL.path
        let inside = rule.resolvedPaths(home: home).contains { root in
            let root = root.standardizedFileURL.path
            return rule.granularity == .path ? path == root : path.hasPrefix(root + "/")
        }
        guard inside else { throw Failure.outsideRule }

        var result: NSURL?
        try FileManager.default.trashItem(at: finding.url, resultingItemURL: &result)
        return result as URL?
    }
}
