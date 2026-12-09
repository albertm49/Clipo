import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Escriu al portapapers i, opcionalment, simula ⌘V a l'app de davant.
/// Simular tecles (CGEvent) SÍ requereix permís d'Accessibilitat.
enum PasteService {

    static var isAccessibilityTrusted: Bool { AXIsProcessTrusted() }

    /// Mostra el diàleg del sistema que porta a Configuració > Privadesa > Accessibilitat.
    static func requestAccessibility() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func write(_ item: ClipItem, imageURL: URL?) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.kind {
        case .image:
            guard let imageURL, let png = try? Data(contentsOf: imageURL) else { return }
            pb.setData(png, forType: .png)
            if let tiff = NSImage(data: png)?.tiffRepresentation {
                pb.setData(tiff, forType: .tiff) // compatibilitat amb apps que només llegeixen TIFF
            }
        default:
            pb.setString(item.text ?? "", forType: .string)
        }
    }

    /// Envia ⌘V a l'app activa. El panell és "non-activating", així que l'app anterior segueix al davant.
    static func simulatePaste() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let key = CGKeyCode(kVK_ANSI_V)
        let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
