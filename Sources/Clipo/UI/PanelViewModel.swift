import Foundation
import Observation

enum KindFilter: String, CaseIterable, Identifiable {
    case all, pinned, text, url, code, color, image

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "Tot"
        case .pinned: "Fixats"
        case .text: "Text"
        case .url: "Enllaços"
        case .code: "Codi"
        case .color: "Colors"
        case .image: "Imatges"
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

    var query = "" { didSet { selectFirst() } }
    var filter: KindFilter = .all { didSet { selectFirst() } }
    var selectedID: UUID?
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
            || item.kind.label.range(of: q, options: options) != nil
            || (item.sourceAppName?.range(of: q, options: options) != nil)
    }

    // MARK: - Accions

    func prepareForShow() {
        query = ""
        filter = .all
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
        guard let item = flatItems.first(where: { $0.id == selectedID }) ?? flatItems.first else { return }
        model.paste(item)
    }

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
        let items = flatItems
        let index = items.firstIndex { $0.id == id } ?? 0
        model.store.delete(id)
        // Manté la selecció a la mateixa posició visual.
        let remaining = flatItems
        selectedID = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
    }
}
