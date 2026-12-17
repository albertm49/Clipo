import AppKit
import Observation

enum KindFilter: String, CaseIterable, Identifiable {
    case all, pinned, text, url, code, color, image

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: String(localized: "Tot")
        case .pinned: String(localized: "Fixats")
        case .text: String(localized: "Text")
        case .url: String(localized: "Enllaços")
        case .code: String(localized: "Codi")
        case .color: String(localized: "Colors")
        case .image: String(localized: "Imatges")
        }
    }

    var symbol: String {
        switch self {
        case .all: "square.stack"
        case .pinned: "pin"
        default: kind?.symbol ?? "circle"
        }
    }

    var kind: ClipKind? { ClipKind(rawValue: rawValue) }
}

/// Estat de la finestra flotant: cerca, filtre i selecció.
@MainActor
@Observable
final class PanelViewModel {

    var query = "" { didSet { marked.removeAll(); selectFirst() } }
    var filter: KindFilter = .all { didSet { marked.removeAll(); selectFirst() } }
    var selectedID: UUID?
    /// Elements marcats per enganxar-los tots junts (selecció múltiple).
    var marked: Set<UUID> = []
    /// Vista prèvia en gran de l'element seleccionat.
    var isPreviewing = false { didSet { if !isPreviewing { isEditing = false } } }
    /// Editant el text de l'element seleccionat (dins de la vista prèvia).
    private(set) var isEditing = false
    /// Text que s'està editant (no es desa fins a ⌘↩).
    var draft = ""
    /// On comença la selecció amb ⇧ (per marcar rangs).
    @ObservationIgnored private var anchorID: UUID?
    /// S'incrementa per demanar a la vista que torni a posar el focus al cercador.
    private(set) var focusToken = 0

    @ObservationIgnored let model: AppModel
    @ObservationIgnored var onClose: (() -> Void)?

    init(model: AppModel) {
        self.model = model
    }

    // MARK: - Dades derivades

    var pinnedItems: [ClipItem] {
        model.store.items.filter { $0.pinned && matches($0) }
    }

    var recentItems: [ClipItem] {
        guard filter != .pinned else { return [] }
        return model.store.items.filter { !$0.pinned && matches($0) }
    }

    /// Ordre de navegació amb teclat: fixats primer, després recents.
    var flatItems: [ClipItem] { pinnedItems + recentItems }

    var hasAnyItems: Bool { !model.store.items.isEmpty }

    private func matches(_ item: ClipItem) -> Bool {
        if let kind = filter.kind, item.kind != kind { return false }
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return (item.text?.range(of: q, options: options) != nil)
            || (item.ocrText?.range(of: q, options: options) != nil) // text dins de les imatges
            || item.kind.label.range(of: q, options: options) != nil
            || (item.sourceAppName?.range(of: q, options: options) != nil)
    }

    // MARK: - Accions

    func prepareForShow() {
        query = ""
        filter = .all
        marked.removeAll()
        isPreviewing = false
        selectFirst()
        focusToken &+= 1
    }

    func selectFirst() {
        selectedID = flatItems.first?.id
    }

    func move(by delta: Int) {
        let items = flatItems
        guard !items.isEmpty else { return }
        let current = items.firstIndex { $0.id == selectedID } ?? -1
        let next = min(max(current + delta, 0), items.count - 1)
        selectedID = items[next].id
    }

    func activateSelected() {
        if !marked.isEmpty { pasteMarked(); return }
        guard let item = flatItems.first(where: { $0.id == selectedID }) ?? flatItems.first else { return }
        model.paste(item)
    }

    var selectedItem: ClipItem? {
        flatItems.first { $0.id == selectedID }
    }

    // MARK: - Vista prèvia, text de les imatges, cua

    func togglePreview() {
        guard selectedItem != nil || isPreviewing else { return }
        isPreviewing.toggle()
    }

    // MARK: - Edició

    /// Els textos, enllaços, codi i colors es poden editar; les imatges no.
    var canEditSelected: Bool { selectedItem.map { $0.kind != .image } ?? false }

    func startEditing() {
        guard let item = selectedItem, item.kind != .image else { NSSound.beep(); return }
        draft = item.text ?? ""
        isPreviewing = true
        isEditing = true
    }

    func saveEdit() {
        guard let id = selectedID else { return }
        guard model.store.updateText(id, to: draft) else { NSSound.beep(); return } // buit: no es desa
        isEditing = false
        focusToken &+= 1
    }

    func cancelEdit() {
        isEditing = false
        focusToken &+= 1
    }

    func copyTextOfSelected() {
        guard let item = selectedItem else { return }
        copyText(of: item)
    }

    func copyText(of item: ClipItem) {
        guard item.kind == .image else { NSSound.beep(); return }
        Task { await model.copyRecognizedText(of: item) }
    }

    /// Envia els elements marcats (o el seleccionat) a la cua d'enganxar.
    func startQueue() {
        let items = marked.isEmpty ? (selectedItem.map { [$0] } ?? []) : markedItems
        marked.removeAll()
        model.startQueue(items)
    }

    // MARK: - Selecció múltiple

    var markedItems: [ClipItem] {
        // En l'ordre en què es van copiar (el més antic primer): 5 captures seguides surten en ordre.
        model.store.items.filter { marked.contains($0.id) }.sorted { $0.createdAt < $1.createdAt }
    }

    var markedImageCount: Int { markedItems.filter { $0.kind == .image }.count }

    func pasteMarked() {
        let items = markedItems
        guard !items.isEmpty else { return }
        marked.removeAll()
        model.paste(items)
    }

    /// ⌘clic: marca o desmarca un element.
    func toggleMark(_ item: ClipItem) {
        // En començar una selecció múltiple, l'element que ja estava seleccionat també hi entra.
        if marked.isEmpty, let current = selectedID, current != item.id { marked.insert(current) }
        if marked.contains(item.id) { marked.remove(item.id) } else { marked.insert(item.id) }
        selectedID = item.id
        anchorID = item.id
    }

    /// ⇧clic: marca tots els elements entre el seleccionat i aquest.
    func markRange(to item: ClipItem) {
        let items = flatItems
        let from = items.firstIndex { $0.id == (anchorID ?? selectedID) } ?? 0
        guard let to = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[min(from, to)...max(from, to)].forEach { marked.insert($0.id) }
        anchorID = items[from].id
        selectedID = item.id
    }

    /// ⇧↑ / ⇧↓: amplia la selecció.
    func extendMark(by delta: Int) {
        let items = flatItems
        guard !items.isEmpty else { return }
        let current = items.firstIndex { $0.id == selectedID } ?? 0
        marked.insert(items[current].id)
        let next = min(max(current + delta, 0), items.count - 1)
        selectedID = items[next].id
        marked.insert(items[next].id)
    }

    /// ⌘A: marca tot el que es veu (amb el filtre i la cerca actuals).
    func markAll() {
        marked = Set(flatItems.map(\.id))
    }

    func clearMarks() { marked.removeAll() }

    func activate(index: Int) {
        let items = flatItems
        guard items.indices.contains(index) else { return }
        model.paste(items[index])
    }

    func activate(_ item: ClipItem) {
        model.paste(item)
    }

    func togglePinSelected() {
        guard let id = selectedID else { return }
        model.store.togglePin(id)
    }

    func togglePin(_ item: ClipItem) {
        model.store.togglePin(item.id)
    }

    var selectedIsImage: Bool {
        flatItems.first { $0.id == selectedID }?.kind == .image
    }

    func saveSelectedImage() {
        if markedImageCount > 0 {
            let images = markedItems.filter { $0.kind == .image }
            let sources = images.compactMap { item in model.store.imageURL(for: item).map { (item, $0) } }
            marked.removeAll()
            onClose?()
            ImageExporter.saveToDownloads(sources)
            return
        }
        guard let item = flatItems.first(where: { $0.id == selectedID }) else { return }
        saveImage(item)
    }

    /// Desa la imatge a Descàrregues i la mostra al Finder.
    func saveImage(_ item: ClipItem) {
        guard item.kind == .image, let url = model.store.imageURL(for: item) else { return }
        onClose?()
        ImageExporter.saveToDownloads(item, source: url)
    }

    func deleteSelected() {
        guard let id = selectedID else { return }
        delete(id)
    }

    func delete(_ id: UUID) {
        marked.remove(id)
        let items = flatItems
        let index = items.firstIndex { $0.id == id } ?? 0
        model.store.delete(id)
        // Manté la selecció a la mateixa posició visual.
        let remaining = flatItems
        selectedID = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
    }
}
