import Foundation

/// Detecció simple i ràpida del tipus de text copiat. Ordre: color → URL → codi → text.
enum ContentClassifier {

    static func classify(_ raw: String) -> ClipKind {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if isHexColor(s) { return .color }
        if isURL(s) { return .url }
        if looksLikeCode(s) { return .code }
        return .text
    }

    /// `#RGB`, `#RGBA`, `#RRGGBB` o `#RRGGBBAA`. Exigim `#` per evitar falsos positius ("deadbeef").
    static func isHexColor(_ s: String) -> Bool {
        s.range(of: #"^#(?:[0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$"#, options: .regularExpression) != nil
    }

    /// Una sola "paraula" amb esquema conegut, o que comença per `www.`.
    static func isURL(_ s: String) -> Bool {
        guard !s.isEmpty, s.count < 4096, !s.contains(where: \.isWhitespace) else { return false }
        if s.lowercased().hasPrefix("www.") { return s.count > 5 && s.dropFirst(4).contains(".") }
        guard let url = URL(string: s), let scheme = url.scheme?.lowercased() else { return false }
        switch scheme {
        case "http", "https": return !(url.host ?? "").isEmpty
        case "ftp", "mailto", "ssh", "file": return true
        default: return false
        }
    }

    /// JSON vàlid o una puntuació heurística de "senyals de codi".
    static func looksLikeCode(_ s: String) -> Bool {
        guard s.count >= 2 else { return false }

        if let first = s.first, first == "{" || first == "[",
           let data = s.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return true
        }

        var score = 0
        let tokens = [
            "func ", "let ", "var ", "const ", "def ", "class ", "import ", "return ",
            "=> ", "->", "#include", "public ", "private ", "fn ", "SELECT ", "</", "/>",
            "console.", "print(", "if (", "for (", "};", "():", "!= nil", "===",
        ]
        for t in tokens where s.contains(t) { score += 1 }

        let lines = s.split(separator: "\n", omittingEmptySubsequences: true)
        if lines.count > 1 {
            let codeLike = lines.filter { line in
                let t = line.trimmingCharacters(in: .whitespaces)
                return t.hasSuffix(";") || t.hasSuffix("{") || t.hasSuffix("}") || t.hasSuffix(")")
            }.count
            if codeLike * 3 >= lines.count { score += 2 }
            if lines.contains(where: { $0.hasPrefix("    ") || $0.hasPrefix("\t") }) { score += 1 }
        }
        return score >= 2
    }
}
