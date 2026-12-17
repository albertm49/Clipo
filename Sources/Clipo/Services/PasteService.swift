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

    /// Diversos elements alhora. Només textos → un sol text, un per línia.
    /// Amb imatges → un element del porta-retalls per cadascun (imatge + fitxer PNG),
    /// perquè xats, correus, Notes o el Finder els rebin tots.
    static func write(many items: [(item: ClipItem, imageURL: URL?)]) {
        let pb = NSPasteboard.general
        pb.clearContents()

        if items.allSatisfy({ $0.item.kind != .image }) {
            let joined = items.compactMap { $0.item.text }.joined(separator: "\n")
            pb.setString(joined, forType: .string)
            return
        }

        var pbItems: [NSPasteboardItem] = []
        for (item, imageURL) in items {
            let pbItem = NSPasteboardItem()
            if item.kind == .image {
                guard let imageURL, let png = try? Data(contentsOf: imageURL) else { continue }
                pbItem.setData(png, forType: .png)
                if let tiff = NSImage(data: png)?.tiffRepresentation {
                    pbItem.setData(tiff, forType: .tiff)
                }
                if let file = ImageExporter.dragFile(for: item, source: imageURL) {
                    pbItem.setString(file.absoluteString, forType: .fileURL)
                }
            } else {
                pbItem.setString(item.text ?? "", forType: .string)
            }
            pbItems.append(pbItem)
        }
        pb.writeObjects(pbItems)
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
