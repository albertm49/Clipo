import SwiftUI

/// Menú de la icona de la barra superior.
struct MenuBarContent: View {
    @Bindable var model: AppModel

    var body: some View {
        if model.queue.isActive {
            Button("Atura la cua (\(model.queue.remaining) pendents)") { model.queue.stop() }
            Divider()
        }

        Button("Obre l'historial") { model.panel?.show() }
            .keyboardShortcut(model.shortcuts.combo(for: .openPanel)?.menuShortcut) // només informatiu; la global és Carbon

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
        Button("Com funciona…") { Welcome.show(model: model) }
        Button("Neteja l'historial…") { model.confirmClearHistory() }
        Button("Configuració…") { SettingsWindow.show() }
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

private extension KeyCombo {
    /// La mateixa combinació en format de menú (per mostrar-la al costat de l'opció).
    var menuShortcut: KeyboardShortcut? {
        let equivalent: KeyEquivalent?
        switch Int(keyCode) {
        case 36: equivalent = .return
        case 48: equivalent = .tab
        case 49: equivalent = .space
        case 51: equivalent = .delete
        case 53: equivalent = .escape
        case 123: equivalent = .leftArrow
        case 124: equivalent = .rightArrow
        case 125: equivalent = .downArrow
        case 126: equivalent = .upArrow
        default: equivalent = key.count == 1 ? KeyEquivalent(Character(key.lowercased())) : nil
        }
        guard let equivalent else { return nil }
        var mods: EventModifiers = []
        if flags.contains(.command) { mods.insert(.command) }
        if flags.contains(.shift) { mods.insert(.shift) }
        if flags.contains(.option) { mods.insert(.option) }
        if flags.contains(.control) { mods.insert(.control) }
        return KeyboardShortcut(equivalent, modifiers: mods)
    }
}
