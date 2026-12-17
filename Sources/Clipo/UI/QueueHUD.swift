import AppKit
import SwiftUI

/// Rètol flotant a baix de la pantalla mentre la cua d'enganxar està activa.
/// No agafa mai el focus: l'app on enganxes continua al davant.
@MainActor
final class QueueHUDController {
    private let panel: NSPanel
    private let queue: PasteQueue

    init(queue: PasteQueue) {
        self.queue = queue
        panel = HUDPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 56),
                         styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        let hosting = NSHostingView(rootView: QueueHUDView(queue: queue))
        hosting.sizingOptions = []
        panel.contentView = hosting
    }

    func update() {
        if queue.isActive {
            position()
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func position() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: (visible.midX - size.width / 2).rounded(), y: visible.minY + 48))
    }
}

private final class HUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private struct QueueHUDView: View {
    let queue: PasteQueue

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "list.number")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("Cua: \(queue.index + 1) de \(queue.items.count) · prem ⌘V")
                    .font(.system(size: 12, weight: .semibold))
                if let item = queue.current {
                    Text(item.kind == .image ? item.previewText : item.previewText.replacingOccurrences(of: "\n", with: " "))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button { queue.skip() } label: {
                Image(systemName: "forward.fill").frame(width: 24, height: 24).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Salta aquest element")
            .accessibilityLabel("Salta aquest element")

            Button { queue.stop() } label: {
                Image(systemName: "xmark.circle.fill").font(.system(size: 16)).frame(width: 24, height: 24).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Atura la cua")
            .accessibilityLabel("Atura la cua")
        }
        .padding(.horizontal, 14)
        .frame(width: 420, height: 56)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.hairline, lineWidth: 1))
    }
}
