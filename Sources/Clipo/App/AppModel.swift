import AppKit
import Observation

/// Punt central: connecta monitor → historial, drecera → panell, i exposa l'estat a les vistes.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    let store = DemoData.isEnabled ? HistoryStore(directory: DemoData.prepareDirectory()) : HistoryStore()

    var captureEnabled: Bool {
        didSet {
            UserDefaults.standard.set(captureEnabled, forKey: Prefs.captureEnabled)
            monitor.isEnabled = captureEnabled
        }
    }

    @ObservationIgnored let monitor = PasteboardMonitor()
    @ObservationIgnored private(set) var panel: PanelController?
    @ObservationIgnored private var hotKey: HotKeyManager?
    @ObservationIgnored private(set) var hotKeyRegistered = false
    @ObservationIgnored private var cleanupTimer: Timer?

    private init() {
        Prefs.registerDefaults()
        captureEnabled = UserDefaults.standard.bool(forKey: Prefs.captureEnabled)
    }

    func start() {
        if DemoData.isEnabled {
            store.replaceAll(with: DemoData.items(imagesDirectory: store.imagesDirectory))
            monitor.isEnabled = false
            panel = PanelController(model: self)
            return
        }
        monitor.isEnabled = captureEnabled
        monitor.onCapture = { [weak self] capture in self?.handle(capture) }
        monitor.start()

        panel = PanelController(model: self)

        let hotKey = HotKeyManager { [weak self] in self?.panel?.toggle() }
        hotKeyRegistered = hotKey.register()
        if !hotKeyRegistered { NSLog("Clipo: no s'ha pogut registrar ⌘⇧V (potser una altra app l'utilitza)") }
        self.hotKey = hotKey

        startAutoCleanup()
        ImageExporter.cleanTemporaryFiles()
    }

    /// Esborra els elements caducats en arrencar, cada hora i en despertar el Mac.
    private func startAutoCleanup() {
        store.removeExpired()
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in
            Task { @MainActor in AppModel.shared.store.removeExpired() }
        }
        cleanupTimer?.tolerance = 300
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { _ in
            Task { @MainActor in AppModel.shared.store.removeExpired() }
        }
    }

    func stop() {
        monitor.stop()
        cleanupTimer?.invalidate()
        store.saveNow()
    }

    // MARK: - Captura

    private func handle(_ capture: PasteboardMonitor.Capture) {
        // No desem res que vingui de la pròpia app.
        if capture.source?.bundleID == Bundle.main.bundleIdentifier,
           Bundle.main.bundleIdentifier != nil { return }

        switch capture.payload {
        case .text(let text):
            if UserDefaults.standard.bool(forKey: Prefs.skipSecrets), SecretDetector.looksSensitive(text) {
                return
            }
            store.addText(text, source: capture.source)
        case .image(let png):
            store.addImage(png, source: capture.source)
        }
    }

    // MARK: - Accions d'usuari

    /// Posa l'element al portapapers (sense enganxar).
    func copy(_ item: ClipItem) {
        PasteService.write(item, imageURL: store.imageURL(for: item))
        monitor.markOwnWrite()
        store.touch(item.id)
    }

    /// Diversos elements de cop (selecció múltiple).
    func paste(_ items: [ClipItem]) {
        guard items.count > 1 else {
            if let item = items.first { paste(item) }
            return
        }
        PasteService.write(many: items.map { ($0, store.imageURL(for: $0)) })
        monitor.markOwnWrite()
        panel?.hide()
        autoPasteIfEnabled()
    }

    /// Copia, tanca el panell i (si està activat) simula ⌘V a l'app de davant.
    func paste(_ item: ClipItem) {
        copy(item)
        panel?.hide()
        autoPasteIfEnabled()
    }

    private func autoPasteIfEnabled() {
        guard UserDefaults.standard.bool(forKey: Prefs.autoPaste) else { return }
        guard PasteService.isAccessibilityTrusted else {
            PasteService.requestAccessibility()
            return
        }
        // Petit marge perquè el panell desaparegui i el focus torni a l'app de destí.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            PasteService.simulatePaste()
        }
    }

    func confirmClearHistory(includePinned: Bool = false) {
        panel?.hide()
        NSApp.activate()
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = includePinned ? "Vols esborrar tot l'historial?" : "Vols esborrar l'historial?"
        alert.informativeText = includePinned
            ? "S'esborraran tots els elements, també els fixats. No es pot desfer."
            : "S'esborraran els elements no fixats. Els fixats es mantindran."
        let delete = alert.addButton(withTitle: "Esborra")
        delete.hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel·la")
        if alert.runModal() == .alertFirstButtonReturn {
            store.clear(keepPinned: !includePinned)
        }
    }
}
