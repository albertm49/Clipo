#!/usr/bin/env swift
// Dibuixa el logo de Clipo i genera Resources/AppIcon.icns + docs/logo.png.
// Ús: swift scripts/make-icon.swift
import AppKit

func drawIcon(size s: CGFloat) -> NSImage {
    NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let u = s / 1024 // unitat: dissenyat sobre 1024

        // Fons: "squircle" estil macOS amb degradat blau → violeta.
        let inset = 100 * u
        let bg = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
        let bgPath = CGPath(roundedRect: bg, cornerWidth: 185 * u, cornerHeight: 185 * u, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10 * u), blur: 28 * u,
                      color: NSColor.black.withAlphaComponent(0.30).cgColor)
        ctx.addPath(bgPath); ctx.setFillColor(NSColor.black.cgColor); ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bgPath); ctx.clip()
        let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [NSColor(srgbRed: 0.36, green: 0.42, blue: 1.00, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.55, green: 0.27, blue: 0.93, alpha: 1).cgColor] as CFArray,
                              locations: [0, 1])!
        ctx.drawLinearGradient(grad, start: CGPoint(x: bg.minX, y: bg.maxY),
                               end: CGPoint(x: bg.maxX, y: bg.minY), options: [])
        // Brillantor suau a dalt.
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.07).cgColor)
        ctx.fillEllipse(in: CGRect(x: bg.minX - 200 * u, y: bg.midY + 40 * u, width: bg.width + 400 * u, height: 700 * u))
        ctx.restoreGState()

        // Targetes apilades (l'historial): dues de darrere, translúcides.
        func card(_ r: CGRect, _ color: NSColor, shadow: Bool) {
            let p = CGPath(roundedRect: r, cornerWidth: 56 * u, cornerHeight: 56 * u, transform: nil)
            ctx.saveGState()
            if shadow {
                ctx.setShadow(offset: CGSize(width: 0, height: -14 * u), blur: 30 * u,
                              color: NSColor.black.withAlphaComponent(0.28).cgColor)
            }
            ctx.addPath(p); ctx.setFillColor(color.cgColor); ctx.fillPath()
            ctx.restoreGState()
        }
        let cw = 470 * u, ch = 540 * u
        let cx = s / 2 - cw / 2, cy = s / 2 - ch / 2 - 30 * u
        card(CGRect(x: cx + 70 * u, y: cy + 110 * u, width: cw - 140 * u, height: ch), NSColor.white.withAlphaComponent(0.28), shadow: false)
        card(CGRect(x: cx + 35 * u, y: cy + 55 * u, width: cw - 70 * u, height: ch), NSColor.white.withAlphaComponent(0.50), shadow: false)
        let front = CGRect(x: cx, y: cy, width: cw, height: ch)
        card(front, .white, shadow: true)

        // Línies de text a la targeta del davant.
        let lineColor = NSColor(srgbRed: 0.45, green: 0.40, blue: 0.95, alpha: 1)
        func line(_ y: CGFloat, _ w: CGFloat, _ a: CGFloat) {
            let r = CGRect(x: front.minX + 70 * u, y: y, width: w, height: 38 * u)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 19 * u, cornerHeight: 19 * u, transform: nil))
            ctx.setFillColor(lineColor.withAlphaComponent(a).cgColor); ctx.fillPath()
        }
        line(front.maxY - 200 * u, 330 * u, 0.95)
        line(front.maxY - 280 * u, 250 * u, 0.45)
        line(front.maxY - 360 * u, 290 * u, 0.45)
        line(front.maxY - 440 * u, 180 * u, 0.45)

        // La pinça del porta-retalls, damunt la targeta.
        let clip = CGRect(x: s / 2 - 105 * u, y: front.maxY - 55 * u, width: 210 * u, height: 110 * u)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6 * u), blur: 14 * u,
                      color: NSColor.black.withAlphaComponent(0.25).cgColor)
        ctx.addPath(CGPath(roundedRect: clip, cornerWidth: 36 * u, cornerHeight: 36 * u, transform: nil))
        ctx.setFillColor(NSColor(srgbRed: 1.0, green: 0.62, blue: 0.20, alpha: 1).cgColor)
        ctx.fillPath()
        ctx.restoreGState()
        let hole = CGRect(x: s / 2 - 45 * u, y: clip.midY - 5 * u, width: 90 * u, height: 30 * u)
        ctx.addPath(CGPath(roundedRect: hole, cornerWidth: 15 * u, cornerHeight: 15 * u, transform: nil))
        ctx.setFillColor(NSColor(srgbRed: 0.85, green: 0.45, blue: 0.08, alpha: 1).cgColor)
        ctx.fillPath()
        return true
    }
}

func writePNG(_ image: NSImage, pixels: Int, to url: URL) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let fm = FileManager.default
let iconset = fm.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try writePNG(drawIcon(size: CGFloat(px)), pixels: px, to: iconset.appendingPathComponent(name))
    }
}
try writePNG(drawIcon(size: 512), pixels: 512, to: root.appendingPathComponent("docs/logo.png"))

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try p.run(); p.waitUntilExit()
print(p.terminationStatus == 0 ? "✓ Resources/AppIcon.icns i docs/logo.png" : "✗ iconutil ha fallat")
