import Foundation

/// Claus de UserDefaults compartides entre serveis (UserDefaults) i vistes (@AppStorage).
enum Prefs {
    static let captureEnabled = "captureEnabled"
    static let maxItems = "maxItems"
    static let skipSecrets = "skipSecrets"
    static let autoPaste = "autoPaste"
    /// Dies que es conserven els elements no fixats (0 = per sempre).
    static let retentionDays = "retentionDays"
    /// Llista d'apps ignorades (JSON de [IgnoredApp]).
    static let ignoredApps = "ignoredApps"
    /// Idioma de la interfície (vegeu AppLanguage). Per defecte, anglès.
    static let appLanguage = "appLanguage"

    static let maxItemsOptions = [25, 50, 100, 200, 500]
    static let retentionDaysOptions = [1, 2, 7, 30, 0]

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            captureEnabled: true,
            maxItems: 100,
            skipSecrets: true,
            autoPaste: false,
            retentionDays: 2,
        ])
    }
}
