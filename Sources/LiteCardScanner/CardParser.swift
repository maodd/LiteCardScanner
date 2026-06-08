import Foundation

enum CardParser {

    // MARK: - Public

    static func extractCardNumber(from observations: [String]) -> String? {
        // Try each observation individually, then the full joined text
        let candidates = observations + [observations.joined(separator: " ")]
        for text in candidates {
            if let number = findCardNumber(in: text) {
                return number
            }
        }
        return nil
    }

    static func extractExpiryDate(from observations: [String]) -> String? {
        for text in observations {
            if let expiry = findExpiryDate(in: text) {
                return expiry
            }
        }
        return nil
    }

    static func extractCardholderName(from observations: [String]) -> String? {
        // Words that appear on cards but are never a person's name
        let blocklist: Set<String> = [
            "VISA", "MASTERCARD", "MAESTRO", "AMEX", "AMERICAN", "EXPRESS",
            "DISCOVER", "UNIONPAY", "JCB", "DINERS", "CLUB", "RUPAY",
            "DEBIT", "CREDIT", "PREPAID", "CONTACTLESS",
            "PLATINUM", "GOLD", "SILVER", "CLASSIC", "STANDARD",
            "SIGNATURE", "INFINITE", "WORLD", "ELITE", "PREMIER", "PREFERRED",
            "VALID", "THRU", "THROUGH", "FROM", "SINCE", "MEMBER", "UNTIL",
            "BANK", "CARD", "ACCOUNT", "AUTHORIZED", "SIGNATORY", "HOLDER",
        ]

        // Two to four uppercase words made of letters, hyphens, apostrophes, or a single dot (initial)
        guard let nameRegex = try? NSRegularExpression(
            pattern: #"^[A-Z][A-Z'\-]{1,19}(?:\s[A-Z][A-Z'\-\.]{0,19}){1,3}$"#
        ) else { return nil }

        for text in observations {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            // Must be all uppercase, no digits
            guard !trimmed.isEmpty,
                  trimmed == trimmed.uppercased(),
                  !trimmed.contains(where: \.isNumber) else { continue }

            let range = NSRange(trimmed.startIndex..., in: trimmed)
            guard nameRegex.firstMatch(in: trimmed, range: range) != nil else { continue }

            let words = trimmed.components(separatedBy: " ")
            guard words.count >= 2,
                  !words.contains(where: { blocklist.contains($0) }) else { continue }

            return trimmed
        }
        return nil
    }

    static func extractCVV(from observations: [String]) -> String? {
        // Pass 1 — explicit label in the same observation: "CVV 123", "CVC: 456", "CID 7890"
        let labeledPattern = "(?i)\\b(?:CVV2?|CVC2?|CID|CSC)[:\\s]+([0-9]{3,4})\\b"
        if let regex = try? NSRegularExpression(pattern: labeledPattern) {
            for text in observations {
                let range = NSRange(text.startIndex..., in: text)
                if let match = regex.firstMatch(in: text, range: range),
                   let gr = Range(match.range(at: 1), in: text) {
                    return String(text[gr])
                }
            }
        }

        // Pass 2 — label in one observation, digits in the next
        let labelOnly = try? NSRegularExpression(pattern: "(?i)\\b(?:CVV2?|CVC2?|CID|CSC)\\b")
        for (i, text) in observations.enumerated() {
            let range = NSRange(text.startIndex..., in: text)
            guard labelOnly?.firstMatch(in: text, range: range) != nil else { continue }
            for j in [i + 1, i - 1] where observations.indices.contains(j) {
                let neighbor = observations[j].trimmingCharacters(in: .whitespaces)
                if (3...4).contains(neighbor.count), neighbor.allSatisfy(\.isNumber) {
                    return neighbor
                }
            }
        }

        // Pass 3 — bare 3-digit observation that isn't part of an expiry (e.g. "07/28")
        // Only used as a last resort; requires a reasonably clean scan.
        let expiryFrag = try? NSRegularExpression(pattern: "\\b(?:0[1-9]|1[0-2])[/\\-]")
        for text in observations {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            guard trimmed.count == 3, trimmed.allSatisfy(\.isNumber) else { continue }
            let r = NSRange(trimmed.startIndex..., in: trimmed)
            if expiryFrag?.firstMatch(in: trimmed, range: r) == nil {
                return trimmed
            }
        }

        return nil
    }

    // MARK: - Private

    private static func findCardNumber(in text: String) -> String? {
        let normalized = text
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "  ", with: " ")

        // Ordered by specificity: spaced formats first, then compact
        let patterns = [
            "(\\d{4} \\d{4} \\d{4} \\d{4})",   // 16-digit spaced
            "(\\d{4} \\d{6} \\d{5})",             // Amex 15-digit spaced
            "(?<!\\d)(\\d{16})(?!\\d)",           // 16-digit compact
            "(?<!\\d)(\\d{15})(?!\\d)",           // 15-digit compact
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(normalized.startIndex..., in: normalized)
            guard let match = regex.firstMatch(in: normalized, range: range),
                  let matchRange = Range(match.range(at: 1), in: normalized) else { continue }
            let digits = String(normalized[matchRange]).filter(\.isNumber)
            guard luhnCheck(digits) else { continue }
            return formatted(digits)
        }
        return nil
    }

    private static func findExpiryDate(in text: String) -> String? {
        let pattern = "\\b(0[1-9]|1[0-2])[/\\-](\\d{2}|\\d{4})\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let matchRange = Range(match.range, in: text) else { return nil }
        return String(text[matchRange])
    }

    private static func formatted(_ digits: String) -> String {
        if digits.count == 15 {
            // Amex: 4-6-5
            return [
                String(digits.prefix(4)),
                String(digits.dropFirst(4).prefix(6)),
                String(digits.dropFirst(10)),
            ].joined(separator: " ")
        }
        // Standard: groups of 4
        return stride(from: 0, to: digits.count, by: 4).map { i -> String in
            let s = digits.index(digits.startIndex, offsetBy: i)
            let e = digits.index(s, offsetBy: min(4, digits.count - i))
            return String(digits[s..<e])
        }.joined(separator: " ")
    }

    private static func luhnCheck(_ number: String) -> Bool {
        guard (13...19).contains(number.count), number.allSatisfy(\.isNumber) else { return false }
        var sum = 0
        for (i, char) in number.reversed().enumerated() {
            var digit = char.wholeNumberValue!
            if i % 2 == 1 {
                digit *= 2
                if digit > 9 { digit -= 9 }
            }
            sum += digit
        }
        return sum % 10 == 0
    }
}
