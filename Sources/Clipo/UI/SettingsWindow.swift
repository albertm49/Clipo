import AppKit
import SwiftUI

/// Finestra de Configuració pròpia (en lloc de l'escena `Settings` de SwiftUI), perquè es pugui
/// obrir des de qualsevol lloc: el menú de la barra, el panell (botó o ⌘,) o el tutorial.
@MainActor
enum SettingsWindow {
    private static var window: NSWindow?
    private static var resizeObserver: NSObjectProtocol?

    static func show() {
        AppModel.shared.panel?.hide()
        NSApp.activate()

        if let window {
            if !window.isVisible { placeOnMouseScreen(window) }
            window.makeKeyAndOrderFront(nil)
            return
        }

        let controller = NSHostingController(rootView: SettingsView(model: AppModel.shared))
        controller.sizingOptions = [.preferredContentSize]
        let newWindow = NSWindow(contentViewController: controller)
        newWindow.title = String(localized: "Configuració")
        newWindow.styleMask = [.titled, .closable]
        newWindow.isReleasedWhenClosed = false
        window = newWindow

        // SwiftUI ajusta la mida just després d'obrir-la: durant el primer segon es torna a centrar.
        resizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification, object: newWindow, queue: .main
        ) { _ in
            MainActor.assumeIsolated { placeOnMouseScreen(newWindow) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if let resizeObserver { NotificationCenter.default.removeObserver(resizeObserver) }
            resizeObserver = nil
        }
        placeOnMouseScreen(newWindow)
        newWindow.makeKeyAndOrderFront(nil)
    }

    /// Centrada a la pantalla on hi ha el ratolí (amb diversos monitors, on estàs mirant).
    private static func placeOnMouseScreen(_ window: NSWindow) {
        let mouse = NSEvent.mouseLocation
        guard let visible = (NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main)?
            .visibleFrame else { return }
        let size = window.frame.size
        window.setFrameOrigin(NSPoint(x: (visible.midX - size.width / 2).rounded(),
                                      y: (visible.midY - size.height / 2).rounded()))
    }
}
