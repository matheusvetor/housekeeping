import Foundation

/// Items and whole rules the person chose to hide. Ignored items are not even measured.
public struct IgnoreList: Codable, Equatable, Sendable {
    /// `Finding.id` values (`ruleID:path`), so the same folder can be ignored for one rule only.
    public var items: Set<String>
    public var ruleIDs: Set<String>

    public init(items: Set<String> = [], ruleIDs: Set<String> = []) {
        self.items = items
        self.ruleIDs = ruleIDs
    }

    public func allows(_ rule: Rule) -> Bool { !ruleIDs.contains(rule.id) }

    public func allows(_ finding: Finding) -> Bool {
        !ruleIDs.contains(finding.ruleID) && !items.contains(finding.id)
    }
}
