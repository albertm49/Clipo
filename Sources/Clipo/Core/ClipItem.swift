import Foundation

/// Tipus de contingut detectat per a cada element de l'historial.
enum ClipKind: String, Codable, CaseIterable, Identifiable {
    case text, url, code, color, image

    var id: String { rawValue }

    var label: String {
        switch self {
        case .text: "Text"
        case .url: "Enllaç"
        case .code: "Codi"
        case .color: "Color"
        case .image: "Imatge"
        }
    }

    /// SF Symbol associat (mai emojis: escalen i s'adapten al tema).
    var symbol: String {
        switch self {
        case .text: "text.alignleft"
        case .url: "link"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .color: "paintpalette"
        case .image: "photo"
        }
    }
}

/// Un element de l'historial. Els textos viuen al JSON; les imatges, en fitxers PNG a part.
struct ClipItem: Identifiable, Codable, Equatable {
    let id: UUID
    var kind: ClipKind
    var text: String?
    var imageFile: String?
    var imagePixelSize: CGSize?
    /// SHA-256 del contingut, per detectar duplicats sense comparar dades grans.
    var contentHash: String
    var createdAt: Date
    var pinned: Bool
    var sourceAppName: String?
    var sourceBundleID: String?

    init(
        id: UUID = UUID(),
        kind: ClipKind,
        text: String? = nil,
        imageFile: String? = nil,
        imagePixelSize: CGSize? = nil,
        contentHash: String,
        createdAt: Date = .now,
        pinned: Bool = false,
        sourceAppName: String? = nil,
        sourceBundleID: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFile = imageFile
        self.imagePixelSize = imagePixelSize
        self.contentHash = contentHash
        self.createdAt = createdAt
        self.pinned = pinned
        self.sourceAppName = sourceAppName
        self.sourceBundleID = sourceBundleID
    }

    /// Copiat en un iPhone/iPad (o un altre Mac) via el Porta-retalls universal.
    var isFromOtherDevice: Bool { sourceBundleID == "clipo.universal-clipboard" }

    /// Text curt per mostrar a la llista (limitat per no penalitzar el render).
    var previewText: String {
        switch kind {
        case .image:
            if let s = imagePixelSize { return "Imatge · \(Int(s.width))×\(Int(s.height))" }
            return "Imatge"
        case .code:
            return String((text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(400))
        default:
            let t = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return String(t.prefix(400))
        }
    }
}
