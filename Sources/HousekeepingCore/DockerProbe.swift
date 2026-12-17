import Foundation

/// Reclaimable Docker space from `docker system df` (read-only), and the fixed prune
/// commands the person confirms in the UI. Volumes are never pruned: they hold data (see CLAUDE.md).
public struct DockerProbe: Sendable {
    static let arguments = ["system", "df", "--format", "{{json .}}"]

    /// Rule id → the only prune commands the app runs, after confirmation. `-f` skips Docker's own prompt.
    static let pruneArguments = [
        "docker.images": ["image", "prune", "--all", "--force"],
        "docker.containers": ["container", "prune", "--force"],
        "docker.build-cache": ["builder", "prune", "--all", "--force"],
    ]

    public static func canPrune(_ rule: Rule) -> Bool { pruneArguments[rule.id] != nil }

    static let candidates = [
        "/usr/local/bin/docker",
        "/opt/homebrew/bin/docker",
        "~/.docker/bin/docker",
    ]

    /// Where Docker Desktop keeps its disk image; findings point here for "Show in Finder".
    static let dataFolder = "Library/Containers/com.docker.docker/Data/vms/0/data"

    /// `docker system df` type → rule id.
    static let ruleIDs = [
        "Images": "docker.images",
        "Containers": "docker.containers",
        "Local Volumes": "docker.volumes",
        "Build Cache": "docker.build-cache",
    ]

    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    /// Empty when Docker is not installed, not running, or slow to answer.
    public func findings() -> [Finding] {
        guard let binary, let output = Self.run(binary, Self.arguments, timeout: 10) else { return [] }
        return Self.parse(output, folder: home.appending(path: Self.dataFolder))
    }

    /// Runs the fixed prune command for a Docker rule. False when not allowed, not installed or it failed.
    public func prune(_ rule: Rule) -> Bool {
        guard let arguments = Self.pruneArguments[rule.id], let binary else { return false }
        return Self.run(binary, arguments, timeout: 300) != nil
    }

    private var binary: String? {
        Self.candidates
            .map { $0.replacingOccurrences(of: "~", with: home.path) }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static func parse(_ output: String, folder: URL) -> [Finding] {
        struct Row: Decodable {
            let `Type`: String
            let Reclaimable: String
            let Active: String
            let TotalCount: String
        }
        return output.split(separator: "\n").compactMap { line in
            guard let row = try? JSONDecoder().decode(Row.self, from: Data(line.utf8)),
                  let ruleID = ruleIDs[row.Type],
                  let bytes = bytes(row.Reclaimable), bytes > 0
            else { return nil }
            return Finding(
                ruleID: ruleID,
                url: folder,
                label: "\(row.TotalCount) total, \(row.Active) in use",
                bytes: bytes,
                lastModified: nil
            )
        }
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

    /// shortcut: polls instead of a termination handler; fine for one small command at a time.
    private static func run(_ binary: String, _ arguments: [String], timeout: TimeInterval) -> String? {
        let process = Process()
        process.executableURL = URL(filePath: binary)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }

        let deadline = Date(timeIntervalSinceNow: timeout)
        while process.isRunning, Date() < deadline { Thread.sleep(forTimeInterval: 0.1) }
        if process.isRunning {
            process.terminate()
            return nil
        }
        guard process.terminationStatus == 0 else { return nil }
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
    }
}
