import AppKit
import Observation

/// Cua d'enganxar: cada ⌘V que fas en qualsevol app enganxa l'element actual
/// i Clipo hi posa el següent. Ideal per omplir formularis (nom, ⌘V, Tab, adreça, ⌘V…).
///
/// Detectar el ⌘V d'altres apps requereix el permís d'Accessibilitat (monitor global de teclat,
/// només d'escolta: el ⌘V arriba a l'app igualment).
@MainActor
@Observable
final class PasteQueue {

    private(set) var items: [ClipItem] = []
    private(set) var index = 0

    var isActive: Bool { !items.isEmpty }
    var current: ClipItem? { items.indices.contains(index) ? items[index] : nil }
    var remaining: Int { max(0, items.count - index) }

    /// Posa un element al porta-retalls (el connecta l'AppModel).
    @ObservationIgnored var write: ((ClipItem) -> Void)?
    @ObservationIgnored var onStateChange: (() -> Void)?

    @ObservationIgnored private var keyMonitor: Any?
    @ObservationIgnored private var advancePending = false

    /// Temps perquè l'app de destí llegeixi el porta-retalls abans de canviar-lo.
    private static let advanceDelay: TimeInterval = 0.35

    func start(_ newItems: [ClipItem]) {
        stop()
        guard !newItems.isEmpty else { return }
        items = newItems
        index = 0
        write?(newItems[0])
        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let flags = event.modifierFlags.intersection(KeyCombo.relevantFlags)
            let isV = event.keyCode == 9 || event.charactersIgnoringModifiers?.lowercased() == "v"
            guard flags == .command, isV else { return }
            MainActor.assumeIsolated { self?.didPaste() }
        }
        onStateChange?()
    }

    func stop() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        advancePending = false
        let wasActive = isActive
        items = []
        index = 0
        if wasActive { onStateChange?() }
    }

    /// Salta l'element actual sense enganxar-lo.
    func skip() { advance() }

    private func didPaste() {
        guard isActive, !advancePending else { return }
        advancePending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.advanceDelay) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.advancePending else { return }
                self.advancePending = false
                self.advance()
            }
        }
    }

    private func advance() {
        guard isActive else { return }
        index += 1
        if let next = current {
            write?(next)
            onStateChange?()
        } else {
            stop() // s'ha acabat: l'últim element es queda al porta-retalls
        }
    }
}
