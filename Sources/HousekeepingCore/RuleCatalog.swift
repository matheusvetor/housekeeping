import Foundation

/// Built-in rules. Each claim must come from an official page listed in `sources` (see CLAUDE.md).
public enum RuleCatalog {
    private static let day: TimeInterval = 86_400

    /// Specific rules first: an item claimed by two rules stays with the first (see `DiskScanner`).
    public static let builtIn: [Rule] = [
        xcodeDerivedData, xcodeDeviceSupport, xcodeArchives,
        homebrew, pip, goBuild,
        dockerImages, dockerContainers, dockerVolumes, dockerBuildCache,
        trash, oldDownloads, iosBackups,
        userCaches,
    ]

    private static let freeUpStorage = RuleSource(
        title: "Apple Support: Free up storage space on Mac",
        url: URL(string: "https://support.apple.com/102624")!
    )
    private static let xcodeForum = RuleSource(
        title: "Apple Developer Forums: What can I safely clean in ~/Library/Developer?",
        url: URL(string: "https://developer.apple.com/forums/thread/812408")!
    )

    public static let xcodeDeviceSupport = Rule(
        id: "xcode.device-support",
        title: "Xcode device support",
        symbol: "iphone",
        sideEffect: "Only needed to debug devices on that OS version; Xcode copies it again when such a device connects.",
        paths: [
            "~/Library/Developer/Xcode/iOS DeviceSupport",
            "~/Library/Developer/Xcode/watchOS DeviceSupport",
            "~/Library/Developer/Xcode/visionOS DeviceSupport",
        ],
        granularity: .children,
        minAge: 90 * day,
        safety: .review,
        sources: [xcodeForum],
        checkedOn: "2026-12-16"
    )

    public static let xcodeArchives = Rule(
        id: "xcode.archives",
        title: "Xcode archives",
        symbol: "archivebox.fill",
        sideEffect: "Archives hold the dSYMs that symbolicate crash reports of builds you shipped. Keep the ones still in use.",
        paths: ["~/Library/Developer/Xcode/Archives"],
        granularity: .children,
        minAge: 180 * day,
        safety: .caution,
        sources: [
            RuleSource(
                title: "Xcode Help: Derived data and archives location",
                url: URL(string: "https://help.apple.com/xcode/mac/current/en.lproj/deva52afe8a4.html")!
            ),
        ],
        checkedOn: "2026-12-16"
    )

    public static let homebrew = Rule(
        id: "dev.homebrew",
        title: "Homebrew downloads",
        symbol: "mug",
        sideEffect: "Downloaded bottles and casks; Homebrew downloads them again if needed. `brew cleanup` removes only outdated ones.",
        paths: ["~/Library/Caches/Homebrew"],
        granularity: .path,
        safety: .safe,
        suggestedCommand: "brew cleanup",
        sources: [RuleSource(title: "Homebrew: brew cleanup", url: URL(string: "https://docs.brew.sh/Manpage")!)],
        checkedOn: "2026-12-16"
    )

    public static let pip = Rule(
        id: "dev.pip",
        title: "pip cache",
        symbol: "shippingbox",
        sideEffect: "Wheels and HTTP responses; pip downloads them again on the next install.",
        paths: ["~/Library/Caches/pip"],
        granularity: .path,
        safety: .safe,
        suggestedCommand: "pip cache purge",
        sources: [RuleSource(title: "pip: Caching", url: URL(string: "https://pip.pypa.io/en/stable/topics/caching/")!)],
        checkedOn: "2026-12-16"
    )

    public static let goBuild = Rule(
        id: "dev.go-build",
        title: "Go build cache",
        symbol: "chevron.left.forwardslash.chevron.right",
        sideEffect: "Go rebuilds it; the next build is slower.",
        paths: ["~/Library/Caches/go-build"],
        granularity: .path,
        safety: .safe,
        suggestedCommand: "go clean -cache",
        sources: [RuleSource(title: "Go: go clean -cache", url: URL(string: "https://pkg.go.dev/cmd/go")!)],
        checkedOn: "2026-12-16"
    )

    // Docker rules have no paths: `DockerProbe` measures them with `docker system df`.
    private static func dockerSource(_ command: String) -> RuleSource {
        RuleSource(
            title: "Docker: docker \(command)",
            url: URL(string: "https://docs.docker.com/reference/cli/docker/\(command.replacingOccurrences(of: " ", with: "/"))/")!
        )
    }

    private static let dockerDisk = RuleSource(
        title: "Docker Desktop for Mac FAQ: disk image",
        url: URL(string: "https://docs.docker.com/desktop/troubleshoot-and-support/faqs/macfaqs/")!
    )

    public static let dockerImages = Rule(
        id: "docker.images",
        title: "Docker images not in use",
        symbol: "shippingbox.fill",
        sideEffect: "Images no container uses; Docker pulls or builds them again when needed. Space comes back to the Mac after a few minutes.",
        paths: [],
        granularity: .path,
        safety: .safe,
        suggestedCommand: "docker image prune -a",
        sources: [dockerSource("image prune"), dockerSource("system df"), dockerDisk],
        checkedOn: "2026-12-16"
    )

    public static let dockerContainers = Rule(
        id: "docker.containers",
        title: "Stopped Docker containers",
        symbol: "stop.circle",
        sideEffect: "Removes every stopped container and anything written inside it.",
        paths: [],
        granularity: .path,
        safety: .review,
        suggestedCommand: "docker container prune",
        sources: [dockerSource("container prune"), dockerSource("system df")],
        checkedOn: "2026-12-16"
    )

    public static let dockerVolumes = Rule(
        id: "docker.volumes",
        title: "Unused Docker volumes",
        symbol: "cylinder",
        sideEffect: "Volumes no container references. They often hold database data that cannot be recovered.",
        paths: [],
        granularity: .path,
        safety: .caution,
        suggestedCommand: "docker volume prune --all",
        sources: [dockerSource("volume prune"), dockerSource("system df")],
        checkedOn: "2026-12-16"
    )

    public static let dockerBuildCache = Rule(
        id: "docker.build-cache",
        title: "Docker build cache",
        symbol: "hammer.circle",
        sideEffect: "Docker rebuilds layers as needed; the next builds are slower.",
        paths: [],
        granularity: .path,
        safety: .safe,
        suggestedCommand: "docker builder prune -a",
        sources: [dockerSource("builder prune"), dockerSource("system df")],
        checkedOn: "2026-12-16"
    )

    public static let trash = Rule(
        id: "user.trash",
        title: "Trash",
        symbol: "trash",
        sideEffect: "Space only comes back when the Trash is emptied. Emptying erases everything in it for good.",
        paths: ["~/.Trash"],
        granularity: .path,
        safety: .safe,
        requiresFullDiskAccess: true,
        sources: [freeUpStorage],
        checkedOn: "2026-12-16"
    )

    public static let oldDownloads = Rule(
        id: "user.old-downloads",
        title: "Old downloads",
        symbol: "arrow.down.circle",
        sideEffect: "Files you downloaded and have not touched in 90 days. They may be your only copy.",
        paths: ["~/Downloads"],
        granularity: .children,
        minAge: 90 * day,
        safety: .caution,
        // Downloads is privacy-protected; reading it without Full Disk Access would prompt at launch.
        requiresFullDiskAccess: true,
        sources: [freeUpStorage],
        checkedOn: "2026-12-16"
    )

    public static let iosBackups = Rule(
        id: "user.ios-backups",
        title: "iPhone and iPad backups",
        symbol: "iphone.gen3",
        sideEffect: "A backup is the only way to restore that device's data. Manage them in the Finder with the device connected.",
        paths: ["~/Library/Application Support/MobileSync/Backup"],
        granularity: .children,
        minAge: 180 * day,
        safety: .caution,
        requiresFullDiskAccess: true,
        sources: [freeUpStorage],
        checkedOn: "2026-12-16"
    )

    public static let xcodeDerivedData = Rule(
        id: "xcode.derived-data",
        title: "Xcode DerivedData",
        symbol: "hammer",
        sideEffect: "Xcode rebuilds it; the next build and index of that project will be slower.",
        paths: ["~/Library/Developer/Xcode/DerivedData"],
        granularity: .children,
        minAge: 14 * day,
        safety: .safe,
        sources: [
            RuleSource(
                title: "Xcode Help: Derived data location",
                url: URL(string: "https://help.apple.com/xcode/mac/current/en.lproj/deva52afe8a4.html")!
            ),
            xcodeForum,
        ],
        checkedOn: "2026-12-16"
    )

    public static let userCaches = Rule(
        id: "user.caches",
        title: "App caches",
        symbol: "archivebox",
        sideEffect: "Apps recreate or download them again; they may open slower the first time.",
        paths: ["~/Library/Caches"],
        granularity: .children,
        minAge: 30 * day,
        safety: .review,
        sources: [
            RuleSource(
                title: "Apple: File System Programming Guide — Library/Caches",
                url: URL(string: "https://developer.apple.com/library/archive/documentation/FileManagement/Conceptual/FileSystemProgrammingGuide/MacOSXDirectories/MacOSXDirectories.html")!
            ),
            freeUpStorage,
        ],
        checkedOn: "2026-12-16"
    )
}
