import Foundation

public struct CardScanResult {
    public let cardNumber: String
    public let expiryDate: String?
    public let cvv: String?
    public let cardholderName: String?

    public init(cardNumber: String, expiryDate: String?, cvv: String? = nil, cardholderName: String? = nil) {
        self.cardNumber = cardNumber
        self.expiryDate = expiryDate
        self.cvv = cvv
        self.cardholderName = cardholderName
    }

    public var maskedCardNumber: String {
        let digits = cardNumber.filter(\.isNumber)
        guard digits.count >= 4 else { return cardNumber }
        let prefix = String(repeating: "•", count: digits.count - 4)
        let last4 = String(digits.suffix(4))
        // Re-format with separators
        let masked = prefix + last4
        return stride(from: 0, to: masked.count, by: 4).map { i -> String in
            let s = masked.index(masked.startIndex, offsetBy: i)
            let e = masked.index(s, offsetBy: min(4, masked.count - i))
            return String(masked[s..<e])
        }.joined(separator: " ")
    }
}
