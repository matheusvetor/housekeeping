import Foundation
import Testing
@testable import HousekeepingCore

/// Measures every built-in rule on this Mac. Opt-in: `HOUSEKEEPING_BENCH=1 swift test -c release --filter ScanBenchmark`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["HOUSEKEEPING_BENCH"] != nil))
struct ScanBenchmark {
    @Test func timePerRule() {
        let scanner = DiskScanner()
        for rule in RuleCatalog.builtIn {
            let clock = ContinuousClock.now
            let findings = scanner.scan(rule: rule)
            let bytes = findings.reduce(0) { $0 + $1.bytes }
            print("BENCH \(rule.id): \(ContinuousClock.now - clock), \(findings.count) items, \(bytes / 1_000_000) MB")
        }
        let clock = ContinuousClock.now
        let docker = DockerProbe().findings()
        print("BENCH docker: \(ContinuousClock.now - clock), \(docker.count) items")
    }
}
