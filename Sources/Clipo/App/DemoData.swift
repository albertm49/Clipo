import AppKit

/// Mode demo (`--demo`): historial d'exemple en una carpeta temporal i sense capturar res.
/// Serveix per fer captures de pantalla sense mostrar el teu historial real.
enum DemoData {
    static let isEnabled = CommandLine.arguments.contains("--demo")

    static let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("ClipoDemo", isDirectory: true)

    static func prepareDirectory() -> URL {
        try? FileManager.default.removeItem(at: directory)
        return directory
    }

    @MainActor
    static func items(imagesDirectory: URL) -> [ClipItem] {
        let now = Date.now
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }
        func text(_ s: String, _ app: String, _ min: Double, pinned: Bool = false) -> ClipItem {
            ClipItem(kind: ContentClassifier.classify(s), text: s, contentHash: UUID().uuidString,
                     createdAt: ago(min), pinned: pinned, sourceAppName: app)
        }

        var list: [ClipItem] = [
            text("Adreça: Carrer de la Mercè, 12, 08002 Barcelona", "Notes", 60 * 26, pinned: true),
            text("#5B6BFF", "Figma", 60 * 30, pinned: true),
            text("https://github.com/albertm49/Clipo", "Safari", 1),
            text("Hola! T'envio el pressupost revisat abans de divendres. Qualsevol cosa em dius.", "Mail", 4),
            text("git commit -m \"Afegeix l'arrossegament d'imatges\"", "Terminal", 9),
            text("func greet(_ name: String) -> String {\n    \"Hola, \\(name)!\"\n}", "Xcode", 18),
            text("#FF9E33", "Figma", 35),
            text("Reunió de seguiment: dijous a les 10:30", "Calendari", 52),
        ]

        if let png = sampleDocumentPNG() {
            let id = UUID()
            let file = "\(id.uuidString).png"
            try? png.write(to: imagesDirectory.appendingPathComponent(file))
            list.insert(ClipItem(id: id, kind: .image, imageFile: file,
                                 imagePixelSize: CGSize(width: 900, height: 520),
                                 contentHash: UUID().uuidString, createdAt: ago(1.5),
                                 sourceAppName: "Captura de pantalla"), at: 2)
        }
        if let png = sampleImagePNG() {
            let id = UUID()
            let file = "\(id.uuidString).png"
            try? png.write(to: imagesDirectory.appendingPathComponent(file))
            list.insert(ClipItem(id: id, kind: .image, imageFile: file,
                                 imagePixelSize: CGSize(width: 1600, height: 1000),
                                 contentHash: UUID().uuidString, createdAt: ago(2),
                                 sourceAppName: "Captura de pantalla"), at: 2)
        }
        return list
    }

    /// Una "captura" d'una factura, amb text perquè l'OCR el llegeixi.
    private static func sampleDocumentPNG() -> Data? {
        let w = 900, h = 520
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: w, height: h).fill()
        NSColor(srgbRed: 0.36, green: 0.42, blue: 1, alpha: 1).setFill()
        NSRect(x: 0, y: h - 90, width: w, height: 90).fill()
        func draw(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor = .black) {
            (s as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
                .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
        }
        draw("FACTURA 2026-0142", 40, CGFloat(h) - 65, 34, .bold, .white)
        draw("Estudi Mercè · Carrer de la Mercè 12, Barcelona", 40, 360, 22, .regular, .darkGray)
        draw("Disseny de la web", 40, 290, 26, .medium); draw("1.200,00 €", 680, 290, 26, .medium)
        draw("Fotografia de producte", 40, 240, 26, .medium); draw("450,00 €", 705, 240, 26, .medium)
        NSColor.lightGray.setFill(); NSRect(x: 40, y: 205, width: w - 80, height: 2).fill()
        draw("Total", 40, 150, 30, .bold); draw("1.650,00 €", 665, 150, 30, .bold)
        draw("Pagament abans del 15 de gener", 40, 60, 20, .regular, .darkGray)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }

    /// Una "foto" sintètica: posta de sol amb muntanyes.
    private static func sampleImagePNG() -> Data? {
        let w = 400, h = 250
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let gc = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = gc
        let ctx = gc.cgContext
        let sky = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                             colors: [NSColor(srgbRed: 1, green: 0.55, blue: 0.35, alpha: 1).cgColor,
                                      NSColor(srgbRed: 0.45, green: 0.35, blue: 0.85, alpha: 1).cgColor] as CFArray,
                             locations: [0, 1])!
        ctx.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        ctx.setFillColor(NSColor(srgbRed: 1, green: 0.85, blue: 0.45, alpha: 1).cgColor)
        ctx.fillEllipse(in: CGRect(x: 230, y: 70, width: 70, height: 70))
        func mountain(_ pts: [CGPoint], _ c: NSColor) {
            ctx.beginPath(); ctx.move(to: CGPoint(x: 0, y: 0))
            pts.forEach { ctx.addLine(to: $0) }
            ctx.addLine(to: CGPoint(x: w, y: 0)); ctx.closePath()
            ctx.setFillColor(c.cgColor); ctx.fillPath()
        }
        mountain([CGPoint(x: 0, y: 90), CGPoint(x: 110, y: 150), CGPoint(x: 210, y: 85), CGPoint(x: 320, y: 140), CGPoint(x: 400, y: 95)],
                 NSColor(srgbRed: 0.35, green: 0.25, blue: 0.55, alpha: 1))
        mountain([CGPoint(x: 0, y: 50), CGPoint(x: 150, y: 95), CGPoint(x: 260, y: 45), CGPoint(x: 400, y: 80)],
                 NSColor(srgbRed: 0.18, green: 0.14, blue: 0.35, alpha: 1))
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}
