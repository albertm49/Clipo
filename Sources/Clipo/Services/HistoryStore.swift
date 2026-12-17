import AppKit
import CryptoKit
import Observation

/// Historial + pins, persistit en local a ~/Library/Application Support/Clipo/.
/// - history.json: metadades i textos
/// - images/<uuid>.png: imatges
@MainActor
@Observable
final class HistoryStore {

    /// Ordenats del més recent al més antic.
    private(set) var items: [ClipItem] = []

    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored let imagesDirectory: URL
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Clipo", isDirectory: true)
        fileURL = base.appendingPathComponent("history.json")
        imagesDirectory = base.appendingPathComponent("images", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        Self.restrictPermissions(base: base, images: imagesDirectory)
        load()
    }

    private var maxItems: Int {
        max(10, UserDefaults.standard.integer(forKey: Prefs.maxItems))
    }

    // MARK: - Afegir

    func addText(_ text: String, source: ClipSource?) {
        let hash = Self.sha256(Data(text.utf8))
        if bumpIfExists(hash: hash, source: source) { return }
        insert(ClipItem(
            kind: ContentClassifier.classify(text),
            text: text,
            contentHash: hash,
            sourceAppName: source?.name,
            sourceBundleID: source?.bundleID
        ))
    }

    /// Retorna l'id de l'element nou (nil si ja existia o no s'ha pogut desar).
    @discardableResult
    func addImage(_ png: Data, source: ClipSource?) -> UUID? {
        let hash = Self.sha256(png)
        if bumpIfExists(hash: hash, source: source) { return nil }

        let id = UUID()
        let fileName = "\(id.uuidString).png"
        do {
            try png.write(to: imagesDirectory.appendingPathComponent(fileName), options: .atomic)
            Self.restrictFile(imagesDirectory.appendingPathComponent(fileName))
        } catch {
            NSLog("Clipo: no s'ha pogut desar la imatge: \(error)")
            return nil
        }
        let size = NSBitmapImageRep(data: png).map { CGSize(width: $0.pixelsWide, height: $0.pixelsHigh) }
        insert(ClipItem(
            id: id,
            kind: .image,
            imageFile: fileName,
            imagePixelSize: size,
            contentHash: hash,
            sourceAppName: source?.name,
            sourceBundleID: source?.bundleID
        ))
        return id
    }

    /// Imatges que encara no s'han passat per l'OCR.
    var imagesPendingOCR: [ClipItem] {
        items.filter { $0.kind == .image && $0.ocrText == nil }
    }

    func setOCRText(_ text: String, for id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].ocrText = text
        scheduleSave()
    }

    func item(_ id: UUID) -> ClipItem? { items.first { $0.id == id } }

    /// Duplicat consecutiu → s'ignora. Duplicat més antic → puja a dalt de tot (sense duplicar-lo).
    private func bumpIfExists(hash: String, source: ClipSource?) -> Bool {
        guard let index = items.firstIndex(where: { $0.contentHash == hash }) else { return false }
        if index == 0 { return true }
        var existing = items.remove(at: index)
        existing.createdAt = .now
        if let source {
            existing.sourceAppName = source.name
            existing.sourceBundleID = source.bundleID
        }
        items.insert(existing, at: 0)
        scheduleSave()
        return true
    }

    private func insert(_ item: ClipItem) {
        items.insert(item, at: 0)
        applyLimit()
        scheduleSave()
    }

    // MARK: - Accions

    /// Marca l'element com a usat ara mateix (puja a dalt de tot).
    func touch(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }), index != 0 else { return }
        var item = items.remove(at: index)
        item.createdAt = .now
        items.insert(item, at: 0)
        scheduleSave()
    }

    /// Canvia el text d'un element (editat des de la vista prèvia). Es torna a classificar
    /// (pot passar de text a enllaç, per exemple). Si queda idèntic a un altre element, es fusionen.
    @discardableResult
    func updateText(_ id: UUID, to text: String) -> Bool {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let index = items.firstIndex(where: { $0.id == id }),
              items[index].kind != .image else { return false }
        let hash = Self.sha256(Data(text.utf8))
        guard hash != items[index].contentHash else { return true }
        items[index].text = text
        items[index].kind = ContentClassifier.classify(text)
        items[index].contentHash = hash
        if let duplicate = items.firstIndex(where: { $0.contentHash == hash && $0.id != id }) {
            if items[duplicate].pinned { items[index].pinned = true }
            items.remove(at: duplicate)
        }
        scheduleSave()
        return true
    }

    func togglePin(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].pinned.toggle()
        applyLimit()
        scheduleSave()
    }

    func delete(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        removeFiles(for: items.remove(at: index))
        scheduleSave()
    }

    func clear(keepPinned: Bool) {
        let removed = items.filter { !keepPinned || !$0.pinned }
        removed.forEach(removeFiles)
        items.removeAll { !keepPinned || !$0.pinned }
        scheduleSave()
    }

    /// Esborra elements de text que semblin secrets (inclosos els fixats). Retorna quants.
    @discardableResult
    func removeSensitive() -> Int {
        let before = items.count
        items.removeAll { item in
            guard let text = item.text else { return false }
            return SecretDetector.looksSensitive(text)
        }
        // El text llegit de les imatges: es tapen els secrets (la imatge es manté).
        for index in items.indices {
            if let ocr = items[index].ocrText { items[index].ocrText = SecretDetector.redact(ocr) }
        }
        scheduleSave()
        return before - items.count
    }

    /// Manté tots els fixats + els N no fixats més recents.
    func applyLimit() {
        var unpinnedSeen = 0
        var kept: [ClipItem] = []
        for item in items {
            if item.pinned {
                kept.append(item)
            } else if unpinnedSeen < maxItems {
                unpinnedSeen += 1
                kept.append(item)
            } else {
                removeFiles(for: item)
            }
        }
        if kept.count != items.count {
            items = kept
            scheduleSave()
        }
    }

    /// Esborra els elements no fixats més antics que el període de retenció. Retorna quants.
    @discardableResult
    func removeExpired(now: Date = .now) -> Int {
        let days = UserDefaults.standard.integer(forKey: Prefs.retentionDays)
        guard days > 0 else { return 0 }
        let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
        let expired = items.filter { !$0.pinned && $0.createdAt < cutoff }
        guard !expired.isEmpty else { return 0 }
        expired.forEach(removeFiles)
        items.removeAll { !$0.pinned && $0.createdAt < cutoff }
        scheduleSave()
        return expired.count
    }

    /// Substitueix l'historial (només per al mode demo).
    func replaceAll(with newItems: [ClipItem]) {
        items = newItems.sorted { $0.pinned && !$1.pinned || ($0.pinned == $1.pinned && $0.createdAt > $1.createdAt) }
    }

    /// Només noms generats per Clipo ("<UUID>.png"): un history.json manipulat no pot apuntar fora de images/.
    func imageURL(for item: ClipItem) -> URL? {
        guard let file = item.imageFile,
              file.range(of: #"^[0-9A-Fa-f-]{36}\.png$"#, options: .regularExpression) != nil else { return nil }
        return imagesDirectory.appendingPathComponent(file)
    }

    /// L'historial només el pot llegir el teu usuari: carpetes 700 i fitxers 600.
    private static func restrictPermissions(base: URL, images: URL) {
        let fm = FileManager.default
        for dir in [base, images] { try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path) }
        let files = [base.appendingPathComponent("history.json")]
            + ((try? fm.contentsOfDirectory(at: images, includingPropertiesForKeys: nil)) ?? [])
        for file in files { try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path) }
    }

    private static func restrictFile(_ url: URL) {
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    // MARK: - Persistència

    private func removeFiles(for item: ClipItem) {
        ImageExporter.removeTemporaryFiles(for: item.id) // còpies per arrossegar o enganxar-ne diverses
        guard let url = imageURL(for: item) else { return }
        try? FileManager.default.removeItem(at: url)
        ThumbnailCache.shared.evict(url)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        do {
            items = try JSONDecoder.clipo.decode([ClipItem].self, from: data)
                .sorted { $0.createdAt > $1.createdAt }
        } catch {
            NSLog("Clipo: historial il·legible, es comença de zero: \(error)")
        }
    }

    /// Desa amb debounce: diverses operacions seguides → una sola escriptura.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        do {
            let data = try JSONEncoder.clipo.encode(items)
            // Nota: .completeFileProtection no fa res en una app de Mac sense sandbox; el que protegeix
            // l'historial són els permisos (només el teu usuari el pot llegir).
            try data.write(to: fileURL, options: [.atomic])
            Self.restrictFile(fileURL)
        } catch {
            NSLog("Clipo: error desant l'historial: \(error)")
        }
    }

    private static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

private extension JSONEncoder {
    static let clipo: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()
}

private extension JSONDecoder {
    static let clipo: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
