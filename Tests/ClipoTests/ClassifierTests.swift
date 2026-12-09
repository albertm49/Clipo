import XCTest
@testable import Clipo

final class ClassifierTests: XCTestCase {

    func testKinds() {
        XCTAssertEqual(ContentClassifier.classify("#FF5733"), .color)
        XCTAssertEqual(ContentClassifier.classify("#abc"), .color)
        XCTAssertEqual(ContentClassifier.classify("https://apple.com/mac"), .url)
        XCTAssertEqual(ContentClassifier.classify("www.example.org"), .url)
        XCTAssertEqual(ContentClassifier.classify(#"{"name": "Clipo", "v": 1}"#), .code)
        XCTAssertEqual(ContentClassifier.classify("func hello() {\n    print(\"hi\")\n}"), .code)
        XCTAssertEqual(ContentClassifier.classify("Bon dia, ens veiem a les cinc."), .text)
        XCTAssertEqual(ContentClassifier.classify("deadbeef"), .text)
    }

    func testSecrets() {
        XCTAssertTrue(SecretDetector.looksSensitive("ghp_" + String(repeating: "a1B2", count: 9)))
        XCTAssertTrue(SecretDetector.looksSensitive("AKIAIOSFODNN7EXAMPLE"))
        XCTAssertTrue(SecretDetector.looksSensitive("password: hunter2hunter2"))
        XCTAssertTrue(SecretDetector.looksSensitive("Xk9#mP2$vL7qR!"))
        XCTAssertFalse(SecretDetector.looksSensitive("Hola, què tal?"))
        XCTAssertFalse(SecretDetector.looksSensitive("userProfileId2"))
        XCTAssertFalse(SecretDetector.looksSensitive("https://github.com/apple/swift"))
        XCTAssertFalse(SecretDetector.looksSensitive("persona.nom@exemple.cat"))
        XCTAssertFalse(SecretDetector.looksSensitive("/Users/me/Documents/file.txt"))
    }

    func testHexComponents() {
        XCTAssertEqual(HexColor.rgbString("#FF5733"), "rgb(255, 87, 51)")
        XCTAssertEqual(HexColor.rgbString("#fff"), "rgb(255, 255, 255)")
    }
}
