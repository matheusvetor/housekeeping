import Foundation

/// Each reclaimable Docker item from `docker system df -v` (read-only), and the removal of the
/// items the person selected and confirmed. Volumes are never removed: they hold data (see CLAUDE.md).
public struct DockerProbe: Sendable {
    static let arguments = ["system", "df", "--verbose", "--format", "{{json .}}"]

    /// Rule id → the command that removes one item, given its Docker id. No `--force` on `rm`:
    /// Docker refuses anything in use. `builder prune` needs `--force` only to skip its own prompt,
    /// and takes one id per call because several `--filter` flags are ANDed.
    static let removeCommands: [String: @Sendable (String) -> [String]] = [
        "docker.images": { ["image", "rm", $0] },
        "docker.containers": { ["container", "rm", $0] },
        "docker.build-cache": { ["builder", "prune", "--all", "--force", "--filter", "id=\($0)"] },
    ]

    public static func canRemove(_ rule: Rule) -> Bool { removeCommands[rule.id] != nil }

    /// The arguments that remove exactly this item, or nil when it is not removable.
    /// The id comes from Docker's own output; only plain ASCII letters and digits are accepted.
    static func removeArguments(_ finding: Finding) -> [String]? {
        let id = finding.url.lastPathComponent
        guard let command = removeCommands[finding.ruleID], !id.isEmpty,
              id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) })
        else { return nil }
        return command(id)
    }

    static let candidates = [
        "/usr/local/bin/docker",
        "/opt/homebrew/bin/docker",
        "~/.docker/bin/docker",
    ]

    /// Where Docker Desktop keeps its disk image; findings point here for "Show in Finder".
    static let dataFolder = "Library/Containers/com.docker.docker/Data/vms/0/data"

    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    /// Empty when Docker is not installed, not running, or slow to answer.
    public func findings() -> [Finding] {
        guard let binary, let output = Self.run(binary, Self.arguments, timeout: 10) else { return [] }
        return Self.parse(output, folder: home.appending(path: Self.dataFolder))
    }

    /// Removes one selected item. False when not allowed, Docker is not installed, or Docker refused.
    public func remove(_ finding: Finding) -> Bool {
        guard let arguments = Self.removeArguments(finding), let binary else { return false }
        return Self.run(binary, arguments, timeout: 120) != nil
    }

    private var binary: String? {
        Self.candidates
            .map { $0.replacingOccurrences(of: "~", with: home.path) }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// One finding per item `prune` would remove, so the person sees exactly what goes.
    /// Each item gets its own path under `folder` (ids stay unique); it does not exist on disk.
    static func parse(_ output: String, folder: URL) -> [Finding] {
        guard let json = try? JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any] else { return [] }
        func rows(_ key: String) -> [[String: Any]] { json[key] as? [[String: Any]] ?? [] }
        func item(_ ruleID: String, _ id: String?, _ label: String, _ size: Any?, _ date: Any?) -> Finding? {
            guard let id, !id.isEmpty, let bytes = (size as? String).flatMap(bytes), bytes > 0 else { return nil }
            return Finding(ruleID: ruleID, url: folder.appending(path: id), label: label, bytes: bytes, lastModified: (date as? String).flatMap(self.date))
        }

        // Images no container uses (stopped ones count): what `image prune -a` removes.
        let images = rows("Images").filter { $0["Containers"] as? String == "0" }.compactMap { row -> Finding? in
            let id = (row["ID"] as? String)?.replacingOccurrences(of: "sha256:", with: "")
            let repo = row["Repository"] as? String ?? "<none>", tag = row["Tag"] as? String ?? "<none>"
            let label = repo == "<none>" ? "Untagged image \(id?.prefix(12) ?? "")" : "\(repo):\(tag)"
            return item("docker.images", id, label, row["UniqueSize"], row["CreatedAt"])
        }
        // Stopped containers: what `container prune` removes (never running or paused ones).
        let containers = rows("Containers").filter { ["exited", "created", "dead"].contains($0["State"] as? String) }.compactMap { row in
            item("docker.containers", row["ID"] as? String,
                 "\(row["Names"] as? String ?? "?") (\(row["Image"] as? String ?? "?")), \(row["Status"] as? String ?? "")",
                 row["Size"], row["CreatedAt"])
        }
        let volumes = rows("Volumes").filter { $0["Links"] as? String == "0" }.compactMap { row in
            item("docker.volumes", row["Name"] as? String, row["Name"] as? String ?? "?", row["Size"], nil)
        }
        let cache = rows("BuildCache").filter { $0["InUse"] as? String == "false" }.compactMap { row in
            let description = row["Description"] as? String ?? ""
            // Sizes add up to the cache's real disk use. Docker's "Reclaimable" leaves shared entries out,
            // so it grows as their partners go; the full size only ever goes down.
            let shared = row["Shared"] as? String == "true"
            let name = description.isEmpty ? "\(row["CacheType"] as? String ?? "cache") \(row["ID"] as? String ?? "")" : description
            return item("docker.build-cache", row["ID"] as? String, shared ? name + " (shared)" : name,
                        row["Size"], row["LastUsedAt"])
        }
        return images + containers + volumes + cache
    }

    /// "2026-12-15 16:59:59 +0000 WET" or "2025-11-25 17:32:55.250348169 +0000 UTC".
    static func date(_ text: String) -> Date? {
        let parts = text.split(separator: " ")
        guard parts.count >= 3 else { return nil }
        let time = parts[1].split(separator: ".")[0]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return formatter.date(from: "\(parts[0]) \(time) \(parts[2])")
    }

    /// Parses Docker's decimal sizes, e.g. "8.861GB (26%)" or "0B".
    static func bytes(_ text: String) -> Int64? {
        let size = text.split(separator: " ").first.map(String.init) ?? ""
        let units: [(String, Double)] = [("TB", 1e12), ("GB", 1e9), ("MB", 1e6), ("kB", 1e3), ("KB", 1e3), ("B", 1)]
        for (unit, factor) in units where size.hasSuffix(unit) {
            guard let value = Double(size.dropLast(unit.count)) else { return nil }
            return Int64(value * factor)
        }
        return nil
    }

    /// Reads the output while the command runs: prune prints one line per removed item, and a
    /// full pipe (64 KB) would block Docker until the timeout. The timer terminates a stuck command.
    static func run(_ binary: String, _ arguments: [String], timeout: TimeInterval) -> String? {
        let process = Process()
        process.executableURL = URL(filePath: binary)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }

        let timer = DispatchWorkItem { [process] in process.terminate() }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timer)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        timer.cancel()
        guard process.terminationReason == .exit, process.terminationStatus == 0 else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
