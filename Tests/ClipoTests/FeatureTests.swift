import AppKit
import Carbon.HIToolbox
import XCTest
@testable import Clipo

final class ShortcutTests: XCTestCase {

    func testDisplayOrderAndNames() {
        let combo = KeyCombo(keyCode: kVK_ANSI_V, modifiers: [.shift, .command, .option, .control], key: "V")
        XCTAssertEqual(combo.display, "⌃⌥⇧⌘V")
        XCTAssertEqual(ShortcutAction.paste.defaultCombo?.display, "↩")
        XCTAssertEqual(ShortcutAction.queue.defaultCombo?.display, "⌥↩")
        XCTAssertEqual(ShortcutAction.openPanel.defaultCombo?.display, "⇧⌘V")
    }

    func testPanelRules() {
        // Lletres soles o ⌫ sense ⌘ impedirien escriure al cercador.
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_A, modifiers: [], key: "A").isUsableInPanel)
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_A, modifiers: [.shift], key: "A").isUsableInPanel)
        XCTAssertFalse(KeyCombo(keyCode: kVK_Delete, modifiers: [], key: "⌫").isUsableInPanel)
        XCTAssertTrue(KeyCombo(keyCode: kVK_Return, modifiers: [], key: "↩").isUsableInPanel)
        XCTAssertTrue(KeyCombo(keyCode: kVK_Tab, modifiers: [], key: "⇥").isUsableInPanel)
        XCTAssertTrue(KeyCombo(keyCode: kVK_ANSI_E, modifiers: [.command], key: "E").isUsableInPanel)
        // Navegació i ⌘1…⌘9 reservats.
        XCTAssertTrue(KeyCombo(keyCode: kVK_DownArrow, modifiers: [], key: "↓").isReservedInPanel)
        XCTAssertTrue(KeyCombo(keyCode: kVK_ANSI_3, modifiers: [.command], key: "3").isReservedInPanel)
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_3, modifiers: [.command, .shift], key: "3").isReservedInPanel)
    }

    func testGlobalRules() {
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_V, modifiers: [.shift], key: "V").isUsableGlobally)
        XCTAssertTrue(KeyCombo(keyCode: kVK_ANSI_V, modifiers: [.control, .option], key: "V").isUsableGlobally)
        XCTAssertTrue(KeyCombo(keyCode: kVK_F5, modifiers: [], key: "F5").isUsableGlobally)
    }

    func testCarbonModifiers() {
        let combo = KeyCombo(keyCode: kVK_ANSI_V, modifiers: [.command, .shift], key: "V")
        XCTAssertEqual(combo.carbonModifiers, UInt32(cmdKey | shiftKey))
    }

    func testDefaultsHaveNoDuplicates() {
        let combos = ShortcutAction.allCases.compactMap(\.defaultCombo)
        XCTAssertEqual(combos.count, Set(combos).count)
    }
}

final class TextRecognizerTests: XCTestCase {

    func testRecognizesTextInImage() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("clipo-ocr-test.png")
        try Self.renderPNG(text: "Factura 2026 Clipo", to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let text = await TextRecognizer.recognize(imageAt: url)
        XCTAssertNotNil(text)
        XCTAssertTrue(text?.localizedCaseInsensitiveContains("Factura") == true, "OCR: \(text ?? "nil")")
        XCTAssertTrue(text?.contains("2026") == true, "OCR: \(text ?? "nil")")
    }

    private static func renderPNG(text: String, to url: URL) throws {
        let size = NSSize(width: 800, height: 200)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        (text as NSString).draw(at: NSPoint(x: 40, y: 70), withAttributes: [
            .font: NSFont.systemFont(ofSize: 56, weight: .semibold), .foregroundColor: NSColor.black,
        ])
        NSGraphicsContext.restoreGraphicsState()
        try rep.representation(using: .png, properties: [:])!.write(to: url)
    }
}

@MainActor
final class EditTextTests: XCTestCase {
    private func makeStore() -> HistoryStore {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return HistoryStore(directory: dir)
    }

    func testEditChangesTextAndKind() {
        let store = makeStore()
        store.addText("hola", source: nil)
        let id = store.items[0].id
        XCTAssertTrue(store.updateText(id, to: "https://example.com"))
        XCTAssertEqual(store.items[0].text, "https://example.com")
        XCTAssertEqual(store.items[0].kind, .url)
    }

    func testEmptyEditIsRejected() {
        let store = makeStore()
        store.addText("hola", source: nil)
        XCTAssertFalse(store.updateText(store.items[0].id, to: "   \n"))
        XCTAssertEqual(store.items[0].text, "hola")
    }

    func testEditIntoDuplicateMerges() {
        let store = makeStore()
        store.addText("primer", source: nil)
        store.togglePin(store.items[0].id)
        store.addText("segon", source: nil)
        let segon = store.items.first { $0.text == "segon" }!.id
        XCTAssertTrue(store.updateText(segon, to: "primer"))
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(store.items[0].id, segon)
        XCTAssertTrue(store.items[0].pinned)
    }
}
