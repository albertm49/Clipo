import Foundation
import ServiceManagement

/// Obrir Clipo en iniciar la sessió, amb l'API moderna `SMAppService` (macOS 13+).
/// Apareix a Configuració del Sistema > General > Ítems d'inici de sessió.
enum LoginItem {
    private static let didSetupKey = "didSetupLoginItem"

    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static var isEnabled: Bool { status == .enabled }
    static var requiresApproval: Bool { status == .requiresApproval }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if status != .enabled { try SMAppService.mainApp.register() }
            } else {
                if status == .enabled || status == .requiresApproval { try SMAppService.mainApp.unregister() }
            }
        } catch {
            NSLog("Clipo: no s'ha pogut canviar l'ítem d'inici de sessió: \(error)")
        }
    }

    /// El primer cop que s'executa des d'un .app, s'activa per defecte.
    /// Després es respecta el que triï l'usuari a Configuració.
    static func setupOnFirstLaunch() {
        guard Bundle.main.bundleURL.pathExtension == "app",
              !UserDefaults.standard.bool(forKey: didSetupKey) else { return }
        setEnabled(true)
        UserDefaults.standard.set(true, forKey: didSetupKey)
    }

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
