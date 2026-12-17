import AppKit
import SwiftUI

/// Tutorial curt que surt el primer cop que s'obre Clipo (i des del menú: "Com funciona…").
@MainActor
enum Welcome {
    private static let shownKey = "didShowWelcome"
    private static var window: NSWindow?

    static func showIfFirstLaunch(model: AppModel) {
        guard !UserDefaults.standard.bool(forKey: shownKey) else { return }
        show(model: model)
    }

    static func show(model: AppModel) {
        UserDefaults.standard.set(true, forKey: shownKey)
        if let window { window.makeKeyAndOrderFront(nil); NSApp.activate(); return }
        let controller = NSHostingController(rootView: WelcomeView(model: model) { close() })
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        self.window = window
    }

    static func close() {
        window?.close()
        window = nil
    }
}

private struct WelcomeStep: Identifiable {
    let id: Int
    let symbol: String
    let tint: Color
    let title: LocalizedStringKey
    let body: LocalizedStringKey
}

struct WelcomeView: View {
    let model: AppModel
    var onFinish: () -> Void

    @State private var page = 0
    @State private var axTrusted = PasteService.isAccessibilityTrusted

    private var open: String { model.shortcuts.display(.openPanel) ?? "⇧⌘V" }
    private var queueKey: String { model.shortcuts.display(.queue) ?? "⌥↩" }
    private var previewKey: String { model.shortcuts.display(.preview) ?? "⇥" }
    private var textKey: String { model.shortcuts.display(.copyText) ?? "⌘T" }

    private var steps: [WelcomeStep] {
        [
            WelcomeStep(id: 0, symbol: "list.clipboard", tint: .accentColor,
                        title: "Et dono la benvinguda a Clipo",
                        body: "Cada cop que copies alguna cosa, Clipo la guarda. Així pots tornar a enganxar el que vas copiar fa una estona: textos, enllaços, colors i imatges.\n\nClipo viu a la barra de menú, a dalt a la dreta."),
            WelcomeStep(id: 1, symbol: "command", tint: .blue,
                        title: "Obre'l amb \(open)",
                        body: "Des de qualsevol app, prem \(open). Escriu per cercar, mou-te amb ↑↓ i prem ↩ per copiar l'element. Després l'enganxes on vulguis amb ⌘V.\n\nPrem \(previewKey) per veure'l en gran abans."),
            WelcomeStep(id: 2, symbol: "list.number", tint: .purple,
                        title: "Diversos de cop i la cua",
                        body: "Marca diversos elements amb ⇧↑↓ i prem ↩ per copiar-los tots alhora.\n\nO prem \(queueKey) per enviar-los a la cua: cada ⌘V que facis enganxarà el següent. Ideal per omplir formularis."),
            WelcomeStep(id: 3, symbol: "text.viewfinder", tint: .teal,
                        title: "Imatges i el seu text",
                        body: "Clipo llegeix el text de les captures, sense internet: les pots cercar pel que hi diu i copiar-ne el text amb \(textKey).\n\nTambé pots arrossegar les imatges a una web o desar-les a Descàrregues amb ⌘S."),
            WelcomeStep(id: 4, symbol: "lock.shield", tint: .green,
                        title: "Privat i a la teva mida",
                        body: "Tot es queda en aquest Mac. Clipo no desa contrasenyes ni res de les apps que ignoris, i esborra sol el que té més de 2 dies (excepte el que fixes).\n\nPots canviar totes les tecles i l'idioma a Configuració."),
        ]
    }

    var body: some View {
        let step = steps[page]
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Image(systemName: step.symbol)
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(step.tint)
                    .frame(width: 92, height: 92)
                    .background(Circle().fill(step.tint.opacity(0.14)))
                    .accessibilityHidden(true)
                Text(step.title)
                    .font(.system(size: 22, weight: .bold))
                    .multilineTextAlignment(.center)
                Text(step.body)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if page == steps.count - 1 && !axTrusted {
                    VStack(spacing: 6) {
                        Text("Per a l'auto-enganxat i la cua, Clipo necessita el permís d'Accessibilitat.")
                            .font(.callout)
                            .multilineTextAlignment(.center)
                        Button("Dona el permís…") {
                            PasteService.requestAccessibility()
                            PasteService.openAccessibilitySettings()
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.1)))
                }
            }
            .padding(.horizontal, 44)
            .padding(.top, 40)
            .frame(maxHeight: .infinity, alignment: .top)
            .id(page)
            .transition(.opacity)

            HStack {
                HStack(spacing: 6) {
                    ForEach(steps) { s in
                        Circle()
                            .fill(s.id == page ? Color.accentColor : Color.primary.opacity(0.2))
                            .frame(width: 7, height: 7)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel(Text("Pas \(page + 1) de \(steps.count)"))
                Spacer()
                if page > 0 {
                    Button("Enrere") { withAnimation(Theme.quick) { page -= 1 } }
                } else {
                    Button("Omet") { onFinish() }
                }
                if page < steps.count - 1 {
                    Button("Següent") { withAnimation(Theme.quick) { page += 1 } }
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("Prova-ho ara") {
                        onFinish()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { model.panel?.show() }
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
            .controlSize(.large)
            .padding(20)
        }
        .frame(width: 520, height: 470)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = PasteService.isAccessibilityTrusted
        }
    }
}
