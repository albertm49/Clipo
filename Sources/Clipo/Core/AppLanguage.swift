import AppKit

/// Idioma de la interfície. Per defecte, anglès; es pot triar un altre a Configuració
/// o seguir l'idioma del Mac.
enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case spanish = "es"
    case catalan = "ca"
    case system = "auto"

    static let defaultLanguage: AppLanguage = .english

    var id: String { rawValue }

    /// Cada idioma amb el seu nom (no es tradueix: així el reconeixes sigui quin sigui l'actual).
    var nativeName: String {
        switch self {
        case .english: "English"
        case .spanish: "Español"
        case .catalan: "Català"
        case .system: String(localized: "Idioma del Mac")
        }
    }

    static var current: AppLanguage {
        UserDefaults.standard.string(forKey: Prefs.appLanguage).flatMap(AppLanguage.init) ?? defaultLanguage
    }

    /// S'ha de cridar en arrencar, abans de mostrar cap text: fixa `AppleLanguages` només per a Clipo.
    static func applyAtLaunch() {
        let defaults = UserDefaults.standard
        switch current {
        case .system: defaults.removeObject(forKey: "AppleLanguages")
        default: defaults.set([current.rawValue], forKey: "AppleLanguages")
        }
    }

    /// Desa l'idioma triat. Es fa efectiu en tornar a obrir Clipo.
    static func select(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: Prefs.appLanguage)
        applyAtLaunch()
    }

    /// L'idioma amb què s'ha obert aquesta sessió (per saber si cal reiniciar).
    static let launchedWith: AppLanguage = current

    /// Tanca Clipo i el torna a obrir (per aplicar un idioma nou).
    static func relaunch() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 0.7; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? task.run()
        NSApp.terminate(nil)
    }
}
