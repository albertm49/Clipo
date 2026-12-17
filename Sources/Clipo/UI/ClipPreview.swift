import SwiftUI

/// Vista prèvia en gran de l'element seleccionat (imatge sencera, text complet, color…).
struct ClipPreview: View {
    let item: ClipItem
    let imageURL: URL?
    var onCopyText: () -> Void

    @State private var image: NSImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            switch item.kind {
            case .image: imageBody
            case .color: colorBody
            default: textBody(item.text ?? "", monospaced: item.kind == .code)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task(id: item.id) {
            guard item.kind == .image, let imageURL else { image = nil; return }
            image = NSImage(contentsOf: imageURL)
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Label(item.kind.label, systemImage: item.kind.symbol)
                .fontWeight(.semibold)
                .foregroundStyle(item.kind.tint)
            if let app = item.sourceAppName {
                Text("·").foregroundStyle(.tertiary)
                Text(app)
            }
            Text("·").foregroundStyle(.tertiary)
            Text(item.createdAt, format: .dateTime.day().month().hour().minute())
            Spacer()
            if let size = item.imagePixelSize {
                Text(verbatim: "\(Int(size.width))×\(Int(size.height))").monospacedDigit()
            } else if let text = item.text {
                Text("\(text.count) caràcters").monospacedDigit()
            }
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    @ViewBuilder
    private var imageBody: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .clipShape(shape)
                    .overlay(shape.strokeBorder(Theme.hairline, lineWidth: 1))
            } else {
                shape.fill(Color.primary.opacity(0.05)).overlay(ProgressView().controlSize(.small))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: item.hasRecognizedText ? 220 : .infinity)

        if item.hasRecognizedText {
            HStack {
                Label("Text de la imatge", systemImage: "text.viewfinder")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Copia el text", action: onCopyText)
                    .controlSize(.small)
            }
            textBody(item.ocrText ?? "", monospaced: false)
        }
    }

    private var colorBody: some View {
        let hex = item.text ?? ""
        return HStack(spacing: 18) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: hex) ?? .gray)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.hairline))
                .frame(width: 140, height: 140)
            VStack(alignment: .leading, spacing: 6) {
                Text(hex.uppercased()).font(.system(size: 22, weight: .semibold, design: .monospaced))
                if let rgb = HexColor.rgbString(hex) {
                    Text(rgb).font(.system(size: 14, design: .monospaced)).foregroundStyle(.secondary)
                }
            }
            .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func textBody(_ text: String, monospaced: Bool) -> some View {
        ScrollView {
            Text(text)
                .font(monospaced ? .system(size: 12.5, design: .monospaced) : .system(size: 13.5))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
        }
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.04)))
    }
}
