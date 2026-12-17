import Foundation
import Testing
@testable import HousekeepingCore

@Suite struct DiskScannerTests {
    /// Creates a temporary home with the given files (relative path → size in bytes).
    private func makeHome(_ files: [String: Int]) throws -> URL {
        let home = FileManager.default.temporaryDirectory
            .appending(path: "housekeeping-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
        for (path, size) in files {
            let url = home.appending(path: path)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try Data(repeating: 7, count: size).write(to: url)
        }
        return home
    }

    private func rule(minAge: TimeInterval = 0, granularity: Rule.Granularity = .children) -> Rule {
        Rule(
            id: "test",
            title: "Test",
            symbol: "folder",
            sideEffect: "None",
            paths: ["~/Cache"],
            granularity: granularity,
            minAge: minAge,
            safety: .safe,
            sources: [RuleSource(title: "Test", url: URL(string: "https://example.com")!)],
            checkedOn: "2026-12-16"
        )
    }

    @Test func reportsOneFindingPerChildWithAllocatedSize() async throws {
        let home = try makeHome([
            "Cache/a/one.bin": 10_000,
            "Cache/a/nested/two.bin": 10_000,
            "Cache/b/three.bin": 5_000,
        ])
        defer { try? FileManager.default.removeItem(at: home) }

        let findings = await DiskScanner(home: home).scan(rules: [rule()])

        #expect(findings.map(\.url.lastPathComponent) == ["a", "b"])
        // Allocated size is rounded up to blocks, so it is at least the logical size.
        #expect(findings[0].bytes >= 20_000)
        #expect(findings[1].bytes >= 5_000)
    }

    @Test func skipsIgnoredItemsAndRules() async throws {
        let home = try makeHome(["Cache/a/one.bin": 1_000, "Cache/b/two.bin": 1_000])
        defer { try? FileManager.default.removeItem(at: home) }
        let scanner = DiskScanner(home: home)
        let first = await scanner.scan(rules: [rule()])
        let ignoredA = try #require(first.first { $0.url.lastPathComponent == "a" })

        let byItem = await scanner.scan(rules: [rule()], ignoring: IgnoreList(items: [ignoredA.id]))
        #expect(byItem.map(\.url.lastPathComponent) == ["b"])

        let byRule = await scanner.scan(rules: [rule()], ignoring: IgnoreList(ruleIDs: ["test"]))
        #expect(byRule.isEmpty)
    }

    @Test func doesNotFollowSymbolicLinks() async throws {
        let home = try makeHome([
            "Cache/a/one.bin": 1_000,
            "Elsewhere/big.bin": 500_000,
        ])
        defer { try? FileManager.default.removeItem(at: home) }
        let fm = FileManager.default
        try fm.createSymbolicLink(
            at: home.appending(path: "Cache/link"), withDestinationURL: home.appending(path: "Elsewhere")
        )
        try fm.createSymbolicLink(
            at: home.appending(path: "Cache/a/inner-link"), withDestinationURL: home.appending(path: "Elsewhere")
        )

        let findings = await DiskScanner(home: home).scan(rules: [rule()])

        #expect(findings.map(\.url.lastPathComponent) == ["a"])
        #expect(findings[0].bytes < 500_000)
    }

    @Test func skipsItemsNewerThanMinAge() async throws {
        let home = try makeHome([
            "Cache/old/file.bin": 1_000,
            "Cache/recent/file.bin": 1_000,
        ])
        defer { try? FileManager.default.removeItem(at: home) }
        let longAgo = Date(timeIntervalSinceNow: -60 * 86_400)
        for path in ["Cache/old/file.bin", "Cache/old"] {
            try FileManager.default.setAttributes(
                [.modificationDate: longAgo], ofItemAtPath: home.appending(path: path).path
            )
        }

        let findings = await DiskScanner(home: home).scan(rules: [rule(minAge: 30 * 86_400)])

        #expect(findings.map(\.url.lastPathComponent) == ["old"])
    }

    @Test func itemClaimedByTwoRulesIsKeptOnceForTheFirstRule() async throws {
        let home = try makeHome(["Cache/brew/x.bin": 1_000, "Cache/other/y.bin": 1_000])
        defer { try? FileManager.default.removeItem(at: home) }
        let specific = Rule(
            id: "specific", title: "Specific", symbol: "folder", sideEffect: "None",
            paths: ["~/Cache/brew"], granularity: .path, safety: .safe,
            sources: rule().sources, checkedOn: "2026-12-16"
        )

        let findings = await DiskScanner(home: home).scan(rules: [specific, rule()])

        #expect(findings.count == 2)
        #expect(findings.first { $0.url.lastPathComponent == "brew" }?.ruleID == "specific")
    }

    @Test func missingPathYieldsNothing() async throws {
        let home = try makeHome([:])
        let findings = await DiskScanner(home: home).scan(rules: [rule(granularity: .path)])
        #expect(findings.isEmpty)
    }

    @Test func everyBuiltInRuleHasSourcesAndCheckDate() {
        for rule in RuleCatalog.builtIn {
            #expect(!rule.sources.isEmpty, "\(rule.id) has no source")
            #expect(rule.checkedOn.count == 10, "\(rule.id) has no checkedOn")
        }
        #expect(Set(RuleCatalog.builtIn.map(\.id)).count == RuleCatalog.builtIn.count)
    }
}
