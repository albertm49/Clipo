import XCTest
@testable import Clipo

final class SecurityTests: XCTestCase {

    func testRedactHidesKeysInOCRText() {
        let key = "sk-proj-" + String(repeating: "Ab3x", count: 8)
        let text = "Configuració\nOPENAI_API_KEY=\(key)\nTot correcte"
        let redacted = SecretDetector.redact(text)
        XCTAssertFalse(redacted.contains(key))
        XCTAssertTrue(redacted.contains("Configuració"))
        XCTAssertTrue(redacted.contains("Tot correcte"))
    }

    func testRedactHidesPasswordLikeLines() {
        let redacted = SecretDetector.redact("Usuari: anna\nXk9#mP2$vL7qR!\nFi")
        XCTAssertFalse(redacted.contains("Xk9#mP2$vL7qR!"))
        XCTAssertTrue(redacted.contains("Usuari: anna"))
    }

    func testLongTextWithKeyIsDetected() {
        let filler = String(repeating: "línia normal de configuració\n", count: 600) // > 8 KB
        let text = filler + "AWS_KEY=AKIAIOSFODNN7EXAMPLE\n"
        XCTAssertTrue(SecretDetector.looksSensitive(text))
        XCTAssertFalse(SecretDetector.looksSensitive(filler))
    }

    @MainActor
    func testImageURLRejectsTamperedFileNames() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipoSecTest-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(directory: dir)
        func item(_ file: String) -> ClipItem { ClipItem(kind: .image, imageFile: file, contentHash: "x") }

        XCTAssertNil(store.imageURL(for: item("../../../Documents/important.txt")))
        XCTAssertNil(store.imageURL(for: item("x.png")))
        let ok = "\(UUID().uuidString).png"
        XCTAssertEqual(store.imageURL(for: item(ok))?.lastPathComponent, ok)
    }

    @MainActor
    func testHistoryFolderIsPrivate() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipoSecTest-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(directory: dir)
        store.addText("hola", source: nil)
        store.saveNow()
        let fm = FileManager.default
        let dirPerms = try fm.attributesOfItem(atPath: dir.path)[.posixPermissions] as? Int
        let filePerms = try fm.attributesOfItem(atPath: dir.appendingPathComponent("history.json").path)[.posixPermissions] as? Int
        XCTAssertEqual(dirPerms, 0o700)
        XCTAssertEqual(filePerms, 0o600)
    }
}
