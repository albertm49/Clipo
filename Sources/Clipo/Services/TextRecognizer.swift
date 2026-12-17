import Foundation
import Vision

/// Llegeix el text de les imatges amb Vision (OCR del mateix Mac, sense internet).
enum TextRecognizer {

    /// Retorna el text trobat ("" si no n'hi ha), o nil si la imatge no s'ha pogut llegir.
    static func recognize(imageAt url: URL) async -> String? {
        await Task.detached(priority: .utility) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true
            let wanted = ["ca-ES", "es-ES", "en-US", "fr-FR", "it-IT", "pt-BR", "de-DE"]
            if let supported = try? request.supportedRecognitionLanguages() {
                request.recognitionLanguages = wanted.filter(supported.contains)
            }
            let handler = VNImageRequestHandler(url: url)
            do {
                try handler.perform([request])
            } catch {
                return nil
            }
            let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            return lines.joined(separator: "\n")
        }.value
    }
}
