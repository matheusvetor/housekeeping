import Foundation

/// Capacity of a volume. "Available" is what Finder shows: it already includes purgeable space.
public struct DiskInfo: Sendable, Hashable {
    public let totalBytes: Int64
    public let availableBytes: Int64

    public init(totalBytes: Int64, availableBytes: Int64) {
        self.totalBytes = totalBytes
        self.availableBytes = availableBytes
    }

    public var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return Double(totalBytes - availableBytes) / Double(totalBytes)
    }

    public static func current(for volume: URL = URL(filePath: "/")) -> DiskInfo? {
        let values = try? volume.resourceValues(forKeys: [
            .volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey,
        ])
        guard let total = values?.volumeTotalCapacity,
              let available = values?.volumeAvailableCapacityForImportantUsage
        else { return nil }
        return DiskInfo(totalBytes: Int64(total), availableBytes: available)
    }
}
