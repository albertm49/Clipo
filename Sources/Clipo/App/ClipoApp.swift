import SwiftUI

@main
struct ClipoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(model: model)
        } label: {
            // Icona diferent quan la captura està en pausa (estat visible d'un cop d'ull).
            Image(systemName: model.captureEnabled ? "list.clipboard" : "clipboard")
                .accessibilityLabel(model.captureEnabled ? "Clipo" : "Clipo (en pausa)")
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(model: model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // També amaga la icona del Dock quan s'executa amb `swift run` (sense Info.plist).
        NSApp.setActivationPolicy(.accessory)
        MainActor.assumeIsolated {
            AppModel.shared.start()
            if !DemoData.isEnabled { LoginItem.setupOnFirstLaunch() }
            // Flag de desenvolupament: obre el panell en arrencar (un cop l'app s'ha assentat).
            if CommandLine.arguments.contains("--show") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { AppModel.shared.panel?.show() }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { AppModel.shared.stop() }
    }
}
