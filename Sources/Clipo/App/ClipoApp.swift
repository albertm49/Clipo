import SwiftUI

@main
struct ClipoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    init() {
        // Abans de mostrar cap text: l'idioma de Clipo (anglès per defecte).
        AppLanguage.applyAtLaunch()
        _ = AppLanguage.launchedWith
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(model: model)
        } label: {
            // Icona diferent quan la captura està en pausa (estat visible d'un cop d'ull).
            Image(systemName: model.queue.isActive ? "list.number" : (model.captureEnabled ? "list.clipboard" : "clipboard"))
                .accessibilityLabel(model.queue.isActive ? LocalizedStringKey("Clipo (cua activa)") : (model.captureEnabled ? LocalizedStringKey("Clipo") : LocalizedStringKey("Clipo (en pausa)")))
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(model: model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor static var devWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // També amaga la icona del Dock quan s'executa amb `swift run` (sense Info.plist).
        NSApp.setActivationPolicy(.accessory)
        MainActor.assumeIsolated {
            AppModel.shared.start()
            if !DemoData.isEnabled {
                LoginItem.setupOnFirstLaunch()
                // Primer cop: tutorial de benvinguda.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { Welcome.showIfFirstLaunch(model: AppModel.shared) }
            }
            if CommandLine.arguments.contains("--welcome") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { Welcome.show(model: AppModel.shared) }
            }
            // Flag de desenvolupament: obre el panell en arrencar (un cop l'app s'ha assentat).
            if CommandLine.arguments.contains(where: { $0.hasPrefix("--settings") }) {
                // Desenvolupament (captures): la mateixa vista de Configuració en una finestra normal.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: AppModel.shared)))
                    window.title = "Clipo"
                    window.center()
                    window.makeKeyAndOrderFront(nil)
                    NSApp.activate()
                    AppDelegate.devWindow = window
                }
            }
            if CommandLine.arguments.contains("--show") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    AppModel.shared.panel?.show()
                    if CommandLine.arguments.contains("--preview") {
                        // Deixa temps a l'OCR de les imatges d'exemple.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { AppModel.shared.panel?.showFirstImagePreview() }
                    }
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { AppModel.shared.stop() }
    }
}
