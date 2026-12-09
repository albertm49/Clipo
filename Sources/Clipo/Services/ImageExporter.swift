import AppKit

/// Converteix les imatges de l'historial en fitxers amb un nom llegible,
/// per poder-les arrossegar o pujar a webs que demanen un fitxer.
enum ImageExporter {

    /// Nom tipus "Clipo 2026-12-09 16.51.23.png" (sense ":" perquè el Finder no els mostra bé).
    static func fileName(for item: ClipItem) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return "Clipo \(f.string(from: item.createdAt)).png"
    }

    /// Còpia temporal amb nom llegible, per arrossegar-la a altres apps.
    static func dragFile(for item: ClipItem, source: URL) -> URL? {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipoDrag", isDirectory: true)
            .appendingPathComponent(item.id.uuidString, isDirectory: true)
        let dest = dir.appendingPathComponent(fileName(for: item))
        if FileManager.default.fileExists(atPath: dest.path) { return dest }
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: dest)
            return dest
        } catch {
            NSLog("Clipo: no s'ha pogut preparar la imatge per arrossegar: \(error)")
            return nil
        }
    }

    /// Desa la imatge a Descàrregues (sense sobreescriure res) i la mostra al Finder.
    @discardableResult
    static func saveToDownloads(_ item: ClipItem, source: URL) -> URL? {
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        let base = (fileName(for: item) as NSString).deletingPathExtension
        var dest = downloads.appendingPathComponent("\(base).png")
        var n = 2
        while FileManager.default.fileExists(atPath: dest.path) {
            dest = downloads.appendingPathComponent("\(base) (\(n)).png")
            n += 1
        }
        do {
            try FileManager.default.copyItem(at: source, to: dest)
            NSWorkspace.shared.activateFileViewerSelecting([dest])
            return dest
        } catch {
            NSLog("Clipo: no s'ha pogut desar la imatge a Descàrregues: \(error)")
            NSSound.beep()
            return nil
        }
    }

    /// Esborra les còpies temporals d'arrossegar (en arrencar).
    static func cleanTemporaryFiles() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipoDrag", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
    }
}
