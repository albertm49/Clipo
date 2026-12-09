import SwiftUI

/// Tokens visuals. Colors semàntics del sistema → funcionen igual en mode clar i fosc.
enum Theme {
    static let rowRadius: CGFloat = 10
    static let tileSize: CGFloat = 34
    static let tileRadius: CGFloat = 8
    static let spacing: CGFloat = 8

    static let hoverFill = Color.primary.opacity(0.06)
    static let selectedFill = Color.accentColor.opacity(0.18)
    static let selectedStroke = Color.accentColor.opacity(0.45)
    static let hairline = Color.primary.opacity(0.08)
    static let quick = Animation.easeOut(duration: 0.15)
}

extension ClipKind {
    var tint: Color {
        switch self {
        case .text: .secondary
        case .url: .blue
        case .code: .purple
        case .color: .orange
        case .image: .teal
        }
    }
}

extension Color {
    /// Accepta #RGB, #RGBA, #RRGGBB, #RRGGBBAA.
    init?(hex: String) {
        guard let rgba = HexColor.components(hex) else { return nil }
        self.init(.sRGB, red: rgba.r, green: rgba.g, blue: rgba.b, opacity: rgba.a)
    }
}

enum HexColor {
    static func components(_ hex: String) -> (r: Double, g: Double, b: Double, a: Double)? {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 || s.count == 4 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6 || s.count == 8, let v = UInt64(s, radix: 16) else { return nil }
        let hasAlpha = s.count == 8
        let shift: UInt64 = hasAlpha ? 8 : 0
        return (
            r: Double((v >> (16 + shift)) & 0xFF) / 255,
            g: Double((v >> (8 + shift)) & 0xFF) / 255,
            b: Double((v >> shift) & 0xFF) / 255,
            a: hasAlpha ? Double(v & 0xFF) / 255 : 1
        )
    }

    static func rgbString(_ hex: String) -> String? {
        guard let c = components(hex) else { return nil }
        return "rgb(\(Int(c.r * 255)), \(Int(c.g * 255)), \(Int(c.b * 255)))"
    }
}
