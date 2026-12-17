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

    let queue = PasteQueue()
    let shortcuts = ShortcutStore.shared
    /// Dreceres globals que no s'han pogut registrar (una altra app ja les fa servir).
    private(set) var failedHotKeys: [ShortcutAction] = []

    @ObservationIgnored let monitor = PasteboardMonitor()
    @ObservationIgnored private(set) var panel: PanelController?
    @ObservationIgnored private var hotKeys: HotKeyManager?
    @ObservationIgnored private var queueHUD: QueueHUDController?
    @ObservationIgnored private var cleanupTimer: Timer?
    /// Cua que espera que concedeixis el permís d'Accessibilitat per començar sola.
    @ObservationIgnored private var pendingQueue: [ClipItem] = []
    @ObservationIgnored private var permissionTimer: Timer?

    private init() {
        Prefs.registerDefaults()
        captureEnabled = UserDefaults.standard.bool(forKey: Prefs.captureEnabled)
    }

    func start() {
        if DemoData.isEnabled {
            store.replaceAll(with: DemoData.items(imagesDirectory: store.imagesDirectory))
            monitor.isEnabled = false
            panel = PanelController(model: self)
            recognizePendingImages()
            return
        }
        monitor.isEnabled = captureEnabled
        monitor.onCapture = { [weak self] capture in self?.handle(capture) }
        monitor.start()

        panel = PanelController(model: self)

        hotKeys = HotKeyManager { [weak self] action in self?.performGlobal(action) }
        registerHotKeys()
        shortcuts.onChange = { [weak self] in self?.registerHotKeys() }

        queue.write = { [weak self] item in
            guard let self else { return }
            PasteService.write(item, imageURL: self.store.imageURL(for: item))
            self.monitor.markOwnWrite()
        }
        let hud = QueueHUDController(queue: queue)
        queueHUD = hud
        queue.onStateChange = { hud.update() }

        startAutoCleanup()
        ImageExporter.cleanTemporaryFiles()
        recognizePendingImages()
    }

    // MARK: - Dreceres globals

    func registerHotKeys() {
        failedHotKeys = hotKeys?.register(shortcuts.combos) ?? []
        for action in failedHotKeys {
            NSLog("Clipo: no s'ha pogut registrar la drecera de \(action.rawValue) (potser una altra app l'utilitza)")
        }
    }

    /// Mentre graves una drecera nova a Configuració, les globals no han d'actuar.
    func suspendHotKeys() { hotKeys?.unregisterAll() }

    private func performGlobal(_ action: ShortcutAction) {
        switch action {
        case .openPanel: panel?.toggle()
        case .stopQueue: queue.stop()
        default: break
        }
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
        queue.stop()
        monitor.stop()
        cleanupTimer?.invalidate()
        store.saveNow()
    }

    // MARK: - Captura

    private func handle(_ capture: PasteboardMonitor.Capture) {
        // Has copiat una altra cosa: la cua d'enganxar ja no té sentit.
        if queue.isActive { queue.stop() }

        // No desem res que vingui de la pròpia app.
        if capture.source?.bundleID == Bundle.main.bundleIdentifier,
           Bundle.main.bundleIdentifier != nil { return }
        // Ni de les apps que has dit que s'ignorin.
        if IgnoredApps.contains(capture.source?.bundleID) { return }

        switch capture.payload {
        case .text(let text):
            if UserDefaults.standard.bool(forKey: Prefs.skipSecrets), SecretDetector.looksSensitive(text) {
                return
            }
            store.addText(text, source: capture.source)
        case .image(let png):
            if let id = store.addImage(png, source: capture.source) { recognizeText(of: id) }
        }
    }

    // MARK: - Text de les imatges (OCR)

    private func recognizeText(of id: UUID) {
        guard let item = store.item(id), let url = store.imageURL(for: item) else { return }
        Task {
            if let text = await TextRecognizer.recognize(imageAt: url) {
                store.setOCRText(sanitizeOCR(text), for: id)
            }
        }
    }

    /// Imatges antigues (d'abans de l'OCR): es llegeixen una rere l'altra, sense pressa.
    private func recognizePendingImages() {
        let pending = store.imagesPendingOCR
        guard !pending.isEmpty else { return }
        Task {
            for item in pending {
                guard let url = store.imageURL(for: item) else { continue }
                if let text = await TextRecognizer.recognize(imageAt: url) {
                    store.setOCRText(sanitizeOCR(text), for: item.id)
                }
            }
        }
    }

    /// Copia (i enganxa, si està activat) el text llegit d'una imatge. També el desa a l'historial.
    func copyRecognizedText(of item: ClipItem) async {
        var text = store.item(item.id)?.ocrText
        if text == nil, let url = store.imageURL(for: item) {
            text = await TextRecognizer.recognize(imageAt: url).map(sanitizeOCR)
            if let text { store.setOCRText(text, for: item.id) }
        }
        guard let text, !text.isEmpty else {
            NSSound.beep()
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        monitor.markOwnWrite()
        store.addText(text, source: ClipSource(name: String(localized: "Text d'una imatge"), bundleID: nil))
        panel?.hide()
        autoPasteIfEnabled()
    }

    /// El text llegit d'una captura passa pel mateix filtre de secrets que el que copies
    /// (si està activat): les claus i contrasenyes es tapen amb "••••••".
    private func sanitizeOCR(_ text: String) -> String {
        UserDefaults.standard.bool(forKey: Prefs.skipSecrets) ? SecretDetector.redact(text) : text
    }

    // MARK: - Cua d'enganxar

    /// Comença la cua amb aquests elements (en l'ordre donat).
    func startQueue(_ items: [ClipItem]) {
        guard !items.isEmpty else { return }
        guard PasteService.isAccessibilityTrusted else {
            panel?.hide()
            explainQueuePermission(for: items)
            return
        }
        panel?.hide()
        queue.start(items)
    }

    /// Mentre és a Configuració del Sistema, mira cada segon si ja té el permís
    /// i, quan el té, comença la cua tal com l'havies demanada (fins a 3 minuts).
    private func waitForPermission(then items: [ClipItem]) {
        pendingQueue = items
        permissionTimer?.invalidate()
        let deadline = Date.now.addingTimeInterval(180)
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in AppModel.shared.checkPendingPermission(deadline: deadline) }
        }
    }

    private func checkPendingPermission(deadline: Date) {
        if PasteService.isAccessibilityTrusted {
            permissionTimer?.invalidate()
            permissionTimer = nil
            let items = pendingQueue
            pendingQueue = []
            queue.start(items)
        } else if Date.now > deadline {
            permissionTimer?.invalidate()
            permissionTimer = nil
            pendingQueue = []
        }
    }

    private func explainQueuePermission(for items: [ClipItem]) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = String(localized: "Cal el permís d'Accessibilitat")
        alert.informativeText = String(localized: "Perquè la cua passi al següent element cada cop que prems ⌘V en una altra app, Clipo ha de poder veure quan ho fas. Activa Clipo a Configuració del Sistema → Privadesa i seguretat → Accessibilitat: la cua començarà sola quan ho facis.")
        alert.addButton(withTitle: String(localized: "Obre la configuració"))
        alert.addButton(withTitle: String(localized: "Cancel·la"))
        if alert.runModal() == .alertFirstButtonReturn {
            PasteService.requestAccessibility()
            PasteService.openAccessibilitySettings()
            waitForPermission(then: items)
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
        alert.messageText = includePinned
            ? String(localized: "Vols esborrar tot l'historial?")
            : String(localized: "Vols esborrar l'historial?")
        alert.informativeText = includePinned
            ? String(localized: "S'esborraran tots els elements, també els fixats. No es pot desfer.")
            : String(localized: "S'esborraran els elements no fixats. Els fixats es mantindran.")
        let delete = alert.addButton(withTitle: String(localized: "Esborra"))
        delete.hasDestructiveAction = true
        alert.addButton(withTitle: String(localized: "Cancel·la"))
        if alert.runModal() == .alertFirstButtonReturn {
            store.clear(keepPinned: !includePinned)
        }
    }
}
