import Foundation

/// Tipus de contingut detectat per a cada element de l'historial.
enum ClipKind: String, Codable, CaseIterable, Identifiable {
    case text, url, code, color, image

    var id: String { rawValue }

    var label: String {
        switch self {
        case .text: String(localized: "Text")
        case .url: String(localized: "Enllaç")
        case .code: String(localized: "Codi")
        case .color: String(localized: "Color")
        case .image: String(localized: "Imatge")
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
    /// Text llegit de la imatge (OCR). nil = encara no s'ha llegit; "" = no en té.
    var ocrText: String?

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
        sourceBundleID: String? = nil,
        ocrText: String? = nil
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
        self.ocrText = ocrText
    }

    /// La imatge té text reconegut.
    var hasRecognizedText: Bool { !(ocrText ?? "").isEmpty }

    /// Copiat en un iPhone/iPad (o un altre Mac) via el Porta-retalls universal.
    var isFromOtherDevice: Bool { sourceBundleID == "clipo.universal-clipboard" }

    /// Text curt per mostrar a la llista (limitat per no penalitzar el render).
    var previewText: String {
        switch kind {
        case .image:
            if let s = imagePixelSize {
                let size = "\(Int(s.width))×\(Int(s.height))" // sense separador de milers
                return String(localized: "Imatge · \(size)")
            }
            return String(localized: "Imatge")
        case .code:
            return String((text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(400))
        default:
            let t = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return String(t.prefix(400))
        }
    }
}
