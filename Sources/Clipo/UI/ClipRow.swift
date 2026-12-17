import SwiftUI

/// Fila d'un element: miniatura/icona · vista prèvia + metadades · accions.
struct ClipRow: View {
    let item: ClipItem
    let shortcutIndex: Int?
    let isSelected: Bool
    var isMarked: Bool = false
    let imageURL: URL?
    var onActivate: () -> Void
    var onToggleMark: () -> Void = {}
    var onPaste: (() -> Void)?
    var onTogglePin: () -> Void
    var onDelete: () -> Void
    var onSaveImage: () -> Void = {}
    var onPreview: () -> Void = {}
    var onCopyText: () -> Void = {}

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 12) {
            LeadingTile(item: item, imageURL: imageURL)
                .overlay(alignment: .topLeading) {
                    if isMarked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color.accentColor)
                            .background(Circle().fill(.white).padding(2))
                            .offset(x: -5, y: -5)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(Theme.quick, value: isMarked)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.previewText)
                    .font(item.kind == .code
                          ? .system(size: 12.5, design: .monospaced)
                          : .system(size: 13))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)

                metadata
            }

            trailing
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.rowRadius, style: .continuous)
                .fill(isSelected || isMarked ? Theme.selectedFill : (isHovering ? Theme.hoverFill : .clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.rowRadius, style: .continuous)
                .strokeBorder(isSelected ? Theme.selectedStroke : .clear, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: Theme.rowRadius, style: .continuous))
        .onHover { hovering in
            withAnimation(Theme.quick) { isHovering = hovering }
        }
        .onTapGesture(perform: onActivate)
        .modifier(ImageDrag(item: item, imageURL: imageURL))
        .help(item.kind == .image ? item.previewText : String((item.text ?? "").prefix(600)))
        .contextMenu {
            Button("Enganxa", action: onPaste ?? onActivate)
            Button("Vista prèvia", action: onPreview)
            Button(isMarked ? LocalizedStringKey("Treu de la selecció") : LocalizedStringKey("Afegeix a la selecció"), action: onToggleMark)
            Button(item.pinned ? LocalizedStringKey("Desfixa") : LocalizedStringKey("Fixa"), action: onTogglePin)
            if item.kind == .image {
                if item.hasRecognizedText {
                    Button("Copia el text de la imatge", action: onCopyText)
                }
                Button("Desa a Descàrregues", action: onSaveImage)
            }
            Divider()
            Button("Esborra", role: .destructive, action: onDelete)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.kind.label): \(item.previewText)")
        .accessibilityHint("Prem Retorn per enganxar")
        .accessibilityAddTraits(isSelected || isMarked ? [.isSelected, .isButton] : .isButton)
    }

    private var metadata: some View {
        HStack(spacing: 5) {
            // El tipus va amb text + color (mai només color).
            Text(item.kind.label)
                .fontWeight(.medium)
                .foregroundStyle(item.kind.tint)
            if item.hasRecognizedText {
                dot
                Label("Té text", systemImage: "text.viewfinder")
                    .labelStyle(.titleAndIcon)
                    .help("Clipo ha llegit el text d'aquesta imatge: el pots cercar i copiar")
            }
            if item.kind == .color, let rgb = HexColor.rgbString(item.text ?? "") {
                dot
                Text(rgb).monospacedDigit()
            }
            if let app = item.sourceAppName {
                dot
                if item.isFromOtherDevice {
                    Label("iPhone o iPad", systemImage: "iphone").labelStyle(.titleAndIcon).lineLimit(1)
                } else {
                    Text(app).lineLimit(1)
                }
            }
            dot
            Text(item.createdAt, format: .relative(presentation: .named))
                .lineLimit(1)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
    }

    private var dot: some View {
        Text("·").foregroundStyle(.tertiary)
    }

    @ViewBuilder
    private var trailing: some View {
        HStack(spacing: 6) {
            // Imatge amb text: botó per copiar-ne només el text (la imatge es copia amb ↩ com sempre).
            if item.hasRecognizedText, isHovering || isSelected {
                Button(action: onCopyText) {
                    Label("Copia el text", systemImage: "text.viewfinder")
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Copia només el text que hi ha a la imatge")
                .transition(.opacity)
            }
            if isHovering || isSelected || item.pinned {
                Button(action: onTogglePin) {
                    Image(systemName: item.pinned ? "pin.fill" : "pin")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(item.pinned ? Color.orange : Color.secondary)
                        .rotationEffect(.degrees(45))
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(item.pinned ? LocalizedStringKey("Desfixa") : LocalizedStringKey("Fixa"))
                .accessibilityLabel(item.pinned ? LocalizedStringKey("Desfixa") : LocalizedStringKey("Fixa"))
                .transition(.opacity)
            }
            if let shortcutIndex {
                Text("⌘\(shortcutIndex)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.tertiary)
                    .frame(width: 26, alignment: .trailing)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Les imatges es poden arrossegar com a fitxer PNG (a una web, al Finder, a un correu…).
private struct ImageDrag: ViewModifier {
    let item: ClipItem
    let imageURL: URL?

    func body(content: Content) -> some View {
        if item.kind == .image, let imageURL {
            content.onDrag {
                guard let file = ImageExporter.dragFile(for: item, source: imageURL),
                      let provider = NSItemProvider(contentsOf: file) else { return NSItemProvider() }
                provider.suggestedName = file.deletingPathExtension().lastPathComponent
                return provider
            } preview: {
                if let thumb = ThumbnailCache.shared.thumbnail(for: imageURL) {
                    Image(nsImage: thumb)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        } else {
            content
        }
    }
}

/// Quadrat a l'esquerra: mostra de color, miniatura d'imatge o icona del tipus.
private struct LeadingTile: View {
    let item: ClipItem
    let imageURL: URL?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
        Group {
            switch item.kind {
            case .color:
                shape.fill(Color(hex: item.text ?? "") ?? .gray)
                    .overlay(shape.strokeBorder(Color.primary.opacity(0.15), lineWidth: 1))
            case .image:
                if let imageURL, let thumb = ThumbnailCache.shared.thumbnail(for: imageURL) {
                    Image(nsImage: thumb)
                        .resizable()
                        .interpolation(.medium)
                        .scaledToFill()
                        .frame(width: Theme.tileSize, height: Theme.tileSize)
                        .clipShape(shape)
                        .overlay(shape.strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
                } else {
                    iconTile(shape)
                }
            default:
                iconTile(shape)
            }
        }
        .frame(width: Theme.tileSize, height: Theme.tileSize)
        .accessibilityHidden(true)
    }

    private func iconTile(_ shape: RoundedRectangle) -> some View {
        shape.fill(item.kind.tint.opacity(0.14))
            .overlay(
                Image(systemName: item.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.kind.tint)
            )
    }
}
