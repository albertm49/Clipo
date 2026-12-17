import AppKit
import SwiftUI

/// Crea, posiciona i mostra/amaga el panell. També centralitza la navegació amb teclat
/// (un monitor local d'esdeveniments és més fiable que onKeyPress quan el TextField té el focus).
@MainActor
final class PanelController: NSObject, NSWindowDelegate {

    static let cornerRadius: CGFloat = 16
    private let panel: FloatingPanel
    private let viewModel: PanelViewModel
    private var keyMonitor: Any?

    init(model: AppModel) {
        viewModel = PanelViewModel(model: model)
        panel = FloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 620, height: 500))
        super.init()

        let effect = NSVisualEffectView()
        effect.material = .popover        // s'adapta a mode clar/fosc
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.maskImage = FloatingPanel.roundedMask(radius: Self.cornerRadius)

        let hosting = NSHostingView(rootView: ClipboardView(vm: viewModel, model: model))
        hosting.sizingOptions = [] // la finestra mana la mida, no l'ideal de SwiftUI
        hosting.translatesAutoresizingMaskIntoConstraints = false
        effect.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: effect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])

        panel.contentView = effect
        panel.delegate = self
        viewModel.onClose = { [weak self] in self?.hide() }
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() { isVisible ? hide() : show() }

    func show() {
        positionOnActiveScreen()
        viewModel.prepareForShow()

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.alphaValue = reduceMotion ? 1 : 0
        panel.makeKeyAndOrderFront(nil)
        if !reduceMotion {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.14
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            }
        }
        installKeyMonitor()
    }

    func hide() {
        removeKeyMonitor()
        panel.orderOut(nil)
    }

    // Clic fora del panell → es tanca (comportament esperat d'un launcher).
    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    /// Centrat horitzontalment a la pantalla del cursor, al terç superior.
    private func positionOnActiveScreen() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let size = panel.frame.size
        let x = visible.midX - size.width / 2
        let y = max(visible.minY + 20, visible.maxY - visible.height * 0.18 - size.height)
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
    }

    // MARK: - Teclat

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isKeyWindow else { return event }
            return self.handleKey(event) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// Retorna `true` si l'esdeveniment s'ha consumit.
    private func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let command = flags.contains(.command)
        let shift = flags.contains(.shift)

        switch Int(event.keyCode) {
        case 125 where shift: viewModel.extendMark(by: 1); return true  // ⇧↓ amplia la selecció
        case 126 where shift: viewModel.extendMark(by: -1); return true // ⇧↑
        case 125: viewModel.move(by: 1); return true            // ↓
        case 126: viewModel.move(by: -1); return true           // ↑
        case 36, 76: viewModel.activateSelected(); return true  // ↩ / Enter del teclat numèric
        case 53:                                                // esc
            if !viewModel.marked.isEmpty { viewModel.clearMarks() }
            else if !viewModel.query.isEmpty { viewModel.query = "" } else { hide() }
            return true
        case 51 where command: viewModel.deleteSelected(); return true // ⌘⌫
        default: break
        }

        guard command, let chars = event.charactersIgnoringModifiers?.lowercased() else { return false }
        switch chars {
        case "p": viewModel.togglePinSelected(); return true
        case "w": hide(); return true
        case "s": viewModel.saveSelectedImage(); return true
        case "a": viewModel.markAll(); return true
        case _ where chars.count == 1 && ("1"..."9").contains(chars):
            viewModel.activate(index: Int(chars)! - 1)
            return true
        default:
            return false
        }
    }
}
