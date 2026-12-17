import AppKit

/// Apps de les quals Clipo no desa res del que hi copies.
struct IgnoredApp: Codable, Hashable, Identifiable {
    var bundleID: String
    var name: String
    var id: String { bundleID }
}

enum IgnoredApps {
    /// Gestors de contrasenyes coneguts: ignorats d'entrada (es poden treure).
    static let defaults: [IgnoredApp] = [
        IgnoredApp(bundleID: "com.apple.Passwords", name: "Contrasenyes"),
        IgnoredApp(bundleID: "com.apple.keychainaccess", name: "Accés a Clauers"),
        IgnoredApp(bundleID: "com.1password.1password", name: "1Password"),
        IgnoredApp(bundleID: "com.agilebits.onepassword7", name: "1Password 7"),
        IgnoredApp(bundleID: "org.keepassxc.keepassxc", name: "KeePassXC"),
        IgnoredApp(bundleID: "com.bitwarden.desktop", name: "Bitwarden"),
    ]

    static func load() -> [IgnoredApp] {
        guard let data = UserDefaults.standard.data(forKey: Prefs.ignoredApps) else { return defaults }
        return (try? JSONDecoder().decode([IgnoredApp].self, from: data)) ?? defaults
    }

    static func save(_ apps: [IgnoredApp]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(apps), forKey: Prefs.ignoredApps)
    }

    static func contains(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return load().contains { $0.bundleID == bundleID }
    }

    static func app(at url: URL) -> IgnoredApp? {
        guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier else { return nil }
        let name = FileManager.default.displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
        return IgnoredApp(bundleID: id, name: name)
    }

    /// Nom de l'app en l'idioma del Mac (si està instal·lada); si no, el que es va desar.
    static func displayName(for app: IgnoredApp) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleID) else { return app.name }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    static func icon(for bundleID: String) -> NSImage? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
