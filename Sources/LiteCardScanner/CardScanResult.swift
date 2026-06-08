import Foundation

public struct CardScanResult {
    public let cardNumber: String
    public let expiryDate: String?
    public let cvv: String?

    public init(cardNumber: String, expiryDate: String?, cvv: String? = nil) {
        self.cardNumber = cardNumber
        self.expiryDate = expiryDate
        self.cvv = cvv
    }

    public var maskedCardNumber: String {
        let digits = cardNumber.filter(\.isNumber)
        guard digits.count >= 4 else { return cardNumber }
        let masked = String(repeating: "•", count: digits.count - 4) + String(digits.suffix(4))
        if digits.count == 15 {
            // Amex 4-6-5
            return [masked.prefix(4), masked.dropFirst(4).prefix(6), masked.dropFirst(10)]
                .map(String.init).joined(separator: " ")
        }
        return stride(from: 0, to: masked.count, by: 4).map { i -> String in
            let s = masked.index(masked.startIndex, offsetBy: i)
            let e = masked.index(s, offsetBy: min(4, masked.count - i))
            return String(masked[s..<e])
        }.joined(separator: " ")
    }
}
