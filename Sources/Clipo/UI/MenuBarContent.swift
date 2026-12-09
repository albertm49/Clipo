import SwiftUI

/// Menú de la icona de la barra superior.
struct MenuBarContent: View {
    @Bindable var model: AppModel

    var body: some View {
        Button("Obre l'historial") { model.panel?.show() }
            .keyboardShortcut("v", modifiers: [.command, .shift]) // només informatiu; la global és Carbon

        Toggle("Captura activa", isOn: $model.captureEnabled)

        let recent = Array(model.store.items.prefix(5))
        if !recent.isEmpty {
            Divider()
            Section("Recents") {
                ForEach(recent) { item in
                    Button(menuTitle(for: item)) { model.copy(item) }
                }
            }
        }

        Divider()
        Button("Neteja l'historial…") { model.confirmClearHistory() }
        SettingsLink { Text("Configuració…") }
            .keyboardShortcut(",")

        Divider()
        Button("Surt de Clipo") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func menuTitle(for item: ClipItem) -> String {
        let single = item.previewText.replacingOccurrences(of: "\n", with: " ")
        return single.count > 48 ? String(single.prefix(48)) + "…" : single
    }
}
