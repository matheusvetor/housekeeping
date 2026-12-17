import Foundation
import IOKit.ps

/// Periodic scan through the system scheduler, which picks a good moment
/// (idle, on power) and may postpone the work.
final class ScanScheduler: @unchecked Sendable {
    static let defaultInterval: TimeInterval = 24 * 60 * 60

    private let activity: NSBackgroundActivityScheduler
    private let work: @Sendable () async -> Void

    init(interval: TimeInterval = defaultInterval, work: @escaping @Sendable () async -> Void) {
        activity = NSBackgroundActivityScheduler(identifier: "com.vetor.housekeeping.scan")
        activity.repeats = true
        activity.interval = interval
        activity.tolerance = interval / 10
        // Background QoS: efficiency cores and throttled disk I/O on Apple Silicon.
        activity.qualityOfService = .background
        self.work = work
    }

    func start() {
        let work = work
        activity.schedule { completion in
            Task {
                await work()
                completion(.finished)
            }
        }
    }

    static var isOnBattery: Bool {
        IOPSGetProvidingPowerSourceType(nil)?.takeUnretainedValue() as String? == kIOPMBatteryPowerKey
    }

    func stop() {
        activity.invalidate()
    }
}
