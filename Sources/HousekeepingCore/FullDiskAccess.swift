import Foundation

/// Full Disk Access never shows a prompt, so it is detected by reading folders only it unlocks.
public enum FullDiskAccess {
    public static func isGranted(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Bool {
        ["Library/Safari", ".Trash"].contains { path in
            (try? FileManager.default.contentsOfDirectory(atPath: home.appending(path: path).path)) != nil
        }
    }

    /// Privacy & Security › Full Disk Access in System Settings.
    public static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )!
}
