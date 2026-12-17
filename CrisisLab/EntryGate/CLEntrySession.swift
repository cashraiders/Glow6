import Foundation

enum DraftSessionVault {
    private static let browseURLKey = "DraftGateShellKit.lastBrowseURL"
    private static let firstLaunchKey = "DraftGateShellKit.isFirstLaunch"

    static var lastBrowseURL: String {
        get { UserDefaults.standard.string(forKey: browseURLKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: browseURLKey) }
    }

    static var isFirstLaunch: Bool {
        get {
            if UserDefaults.standard.object(forKey: firstLaunchKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: firstLaunchKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: firstLaunchKey) }
    }
}
