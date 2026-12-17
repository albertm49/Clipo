import Foundation

/// Heurístiques per detectar cadenes que semblen claus d'API, tokens o contrasenyes.
/// Prioritza no desar res sensible: millor algun fals positiu que filtrar un secret.
enum SecretDetector {

    /// Formats coneguts de credencials.
    private static let patterns: [NSRegularExpression] = [
        #"AKIA[0-9A-Z]{16}"#,                                  // AWS access key
        #"gh[pousr]_[A-Za-z0-9]{30,}"#,                        // GitHub token
        #"github_pat_[A-Za-z0-9_]{40,}"#,                      // GitHub fine-grained
        #"sk-(?:ant-|proj-)?[A-Za-z0-9_\-]{20,}"#,             // Anthropic / OpenAI
        #"sk_(?:live|test)_[A-Za-z0-9]{16,}"#,                 // Stripe
        #"xox[abprs]-[A-Za-z0-9-]{10,}"#,                      // Slack
        #"AIza[0-9A-Za-z_\-]{35}"#,                            // Google API key
        #"eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"#, // JWT
        #"-----BEGIN [A-Z ]*PRIVATE KEY-----"#,                // Claus privades PEM
        #"(?i)\b(password|passwd|pwd|secret|token|api[_-]?key|contrasenya)\s*[:=]\s*\S{6,}"#,
    ].compactMap { try? NSRegularExpression(pattern: $0) }

    static func looksSensitive(_ raw: String) -> Bool {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return false }
        // Els formats coneguts es busquen sempre, encara que el text sigui llarg (un .env sencer…).
        let range = NSRange(s.startIndex..., in: s)
        if patterns.contains(where: { $0.firstMatch(in: s, range: range) != nil }) { return true }
        return looksLikePassword(s)
    }

    /// Tapa els secrets d'un text llarg (p. ex. el text llegit d'una captura) en lloc de descartar-lo:
    /// les claus conegudes i les línies que semblen una contrasenya es substitueixen per "••••••".
    static func redact(_ text: String) -> String {
        var result = text
        for pattern in patterns {
            let range = NSRange(result.startIndex..., in: result)
            result = pattern.stringByReplacingMatches(in: result, range: range, withTemplate: "••••••")
        }
        return result
            .components(separatedBy: "\n")
            .map { line in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                return looksLikePassword(trimmed) ? "••••••" : line
            }
            .joined(separator: "\n")
    }

    /// Un sol "token" sense espais, amb barreja de classes de caràcters i alta entropia.
    static func looksLikePassword(_ s: String) -> Bool {
        guard (12...128).contains(s.count), !s.contains(where: \.isWhitespace) else { return false }
        if ContentClassifier.isURL(s) || ContentClassifier.isHexColor(s) { return false }
        // Rutes de fitxer i adreces de correu no són secrets.
        if s.hasPrefix("/") || s.hasPrefix("~/") { return false }
        if s.range(of: #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil {
            return false
        }

        let hasLower = s.contains(where: \.isLowercase)
        let hasUpper = s.contains(where: \.isUppercase)
        let hasDigit = s.contains(where: \.isNumber)
        let symbols = s.filter { !$0.isLetter && !$0.isNumber }
        let hasStrongSymbol = symbols.contains { !"_-.".contains($0) }
        let classes = [hasLower, hasUpper, hasDigit, !symbols.isEmpty].filter { $0 }.count

        // Evita marcar identificadors tipus `userProfileId2`:
        // exigim un símbol "fort", les 4 classes, o una cadena llarga tipus clau.
        let shapeMatches = (classes >= 3 && hasStrongSymbol)
            || classes == 4
            || (s.count >= 24 && hasDigit && (hasLower || hasUpper) && classes >= 3)
        return shapeMatches && shannonEntropy(s) >= 3.0
    }

    static func shannonEntropy(_ s: String) -> Double {
        var freq: [Character: Int] = [:]
        for c in s { freq[c, default: 0] += 1 }
        let n = Double(s.count)
        return freq.values.reduce(0) { acc, count in
            let p = Double(count) / n
            return acc - p * log2(p)
        }
    }
}
