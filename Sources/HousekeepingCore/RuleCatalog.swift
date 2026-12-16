import Foundation

/// Built-in rules. Each claim must come from an official page listed in `sources` (see CLAUDE.md).
public enum RuleCatalog {
    private static let day: TimeInterval = 86_400

    public static let builtIn: [Rule] = [xcodeDerivedData, userCaches]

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
            RuleSource(
                title: "Apple Support: Free up storage space on Mac",
                url: URL(string: "https://support.apple.com/102624")!
            ),
        ],
        checkedOn: "2026-12-16"
    )
}
