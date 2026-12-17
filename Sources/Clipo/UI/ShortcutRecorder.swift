import AppKit
import SwiftUI

/// Botó per gravar una drecera: hi fas clic, prems la combinació i queda desada.
/// esc cancel·la; la ✕ treu la drecera.
struct ShortcutRecorder: View {
    let action: ShortcutAction
    @Bindable var store: ShortcutStore
    var onRecordingChange: (Bool) -> Void = { _ in }
    var onMessage: (String?) -> Void = { _ in }

    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 4) {
            Button(action: toggleRecording) {
                Text(label)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(isRecording ? Color.accentColor : (store.combo(for: action) == nil ? .secondary : .primary))
                    .frame(minWidth: 96)
            }
            .buttonStyle(.bordered)
            .help(isRecording ? LocalizedStringKey("Prem la combinació nova (esc per cancel·lar)") : LocalizedStringKey("Fes clic per canviar la drecera"))
            .accessibilityLabel(Text("\(action.title): \(label)"))

            Button {
                stopRecording()
                store.set(nil, for: action)
                onMessage(nil)
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .opacity(store.combo(for: action) == nil ? 0 : 1)
            .disabled(store.combo(for: action) == nil)
            .help("Treu la drecera")
            .accessibilityLabel("Treu la drecera")
        }
        .onDisappear(perform: stopRecording)
    }

    private var label: String {
        if isRecording { return String(localized: "Prem les tecles…") }
        return store.display(action) ?? String(localized: "Cap")
    }

    private func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        isRecording = true
        onRecordingChange(true)
        onMessage(nil)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if isRecording {
            isRecording = false
            onRecordingChange(false)
        }
    }

    private func handle(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection(KeyCombo.relevantFlags)
        if event.keyCode == 53 && flags.isEmpty { stopRecording(); return } // esc: cancel·la
        guard let combo = KeyCombo(event: event) else { NSSound.beep(); return }

        if action.isGlobal {
            guard combo.isUsableGlobally else {
                NSSound.beep()
                onMessage(String(localized: "Una drecera global ha de portar ⌘, ⌥ o ⌃."))
                return
            }
        } else {
            guard !combo.isReservedInPanel else {
                NSSound.beep()
                onMessage(String(localized: "\(combo.display) ja el fa servir el panell (navegar, tancar o ⌘1…⌘9)."))
                return
            }
            guard combo.isUsableInPanel else {
                NSSound.beep()
                onMessage(String(localized: "Sense ⌘, ⌥ o ⌃, aquesta tecla impediria escriure al cercador."))
                return
            }
        }

        let displaced = store.set(combo, for: action)
        stopRecording()
        if let displaced {
            onMessage(String(localized: "\(combo.display) feia «\(displaced.title)»: ara aquella acció no té drecera."))
        } else {
            onMessage(nil)
        }
    }
}
