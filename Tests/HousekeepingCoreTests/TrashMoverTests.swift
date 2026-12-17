import Foundation
import Testing
@testable import HousekeepingCore

@Suite struct TrashMoverTests {
    @Test func onlySafeAndReviewFolderRulesAllowTrash() {
        let allowed = Set(RuleCatalog.builtIn.filter(\.allowsMoveToTrash).map(\.id))
        #expect(allowed.contains("xcode.derived-data"))
        #expect(allowed.contains("user.caches"))
        #expect(allowed.contains("user.old-downloads"))
        for rule in RuleCatalog.builtIn where (rule.safety == .caution && rule.id != "user.old-downloads") || rule.paths.isEmpty {
            #expect(!allowed.contains(rule.id), "\(rule.id) must not be trashable")
        }
        #expect(!allowed.contains("user.trash"))
    }

    @Test func refusesItemsOutsideTheRuleFolders() throws {
        let home = URL(filePath: "/tmp/home")
        let rule = RuleCatalog.xcodeDerivedData
        let outside = Finding(ruleID: rule.id, url: URL(filePath: "/tmp/home/Documents/thesis"), bytes: 1, lastModified: nil)
        let sibling = Finding(ruleID: rule.id, url: URL(filePath: "/tmp/home/Library/Developer/Xcode/DerivedDataX"), bytes: 1, lastModified: nil)

        #expect(throws: TrashMover.Failure.outsideRule) { try TrashMover.move(outside, rule: rule, home: home) }
        #expect(throws: TrashMover.Failure.outsideRule) { try TrashMover.move(sibling, rule: rule, home: home) }
    }

    @Test func emptyTrashOnlyAsksTheFinder() {
        #expect(TrashMover.emptyTrashArguments.filter { $0 != "-e" } == [
            "with timeout of 3600 seconds", "tell application \"Finder\" to empty trash", "end timeout",
        ])
    }

    @Test func refusesCautionRules() {
        let rule = RuleCatalog.iosBackups
        let finding = Finding(ruleID: rule.id, url: URL(filePath: "/tmp/x"), bytes: 1, lastModified: nil)
        #expect(throws: TrashMover.Failure.notAllowed) { try TrashMover.move(finding, rule: rule) }
    }

    @Test func movesAnItemInsideTheRuleToTheTrash() throws {
        let home = FileManager.default.temporaryDirectory.appending(path: "hk-trash-\(UUID().uuidString)")
        let item = home.appending(path: "Library/Developer/Xcode/DerivedData/App-abc")
        try FileManager.default.createDirectory(at: item, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let finding = Finding(ruleID: RuleCatalog.xcodeDerivedData.id, url: item, bytes: 1, lastModified: nil)

        let trashed = try TrashMover.move(finding, rule: RuleCatalog.xcodeDerivedData, home: home)

        #expect(!FileManager.default.fileExists(atPath: item.path))
        if let trashed { try? FileManager.default.removeItem(at: trashed) }
    }
}
