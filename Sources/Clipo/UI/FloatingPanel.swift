import AppKit

/// Panell flotant tipus Spotlight:
/// - `.nonactivatingPanel`: rep el teclat sense activar Clipo, així l'app on treballes
///   continua sent la de davant i ⌘V hi arriba directament.
/// - Sense barra de títol; vora arrodonida amb NSVisualEffectView (material natiu, vibrancy real).
final class FloatingPanel: NSPanel {

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        // No movible: si ho fos, arrossegar una imatge mouria tot el panell.
        isMovableByWindowBackground = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        animationBehavior = .utilityWindow
    }

    // Un panell borderless no pot ser key per defecte: ho necessitem per al camp de cerca.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Màscara amb cantonades arrodonides, estirable (9-slice) per a qualsevol mida.
    static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
