import XCTest
@testable import LiteCardScanner

final class CardParserTests: XCTestCase {

    // MARK: - Card number

    func test_cardNumber_spacedVisa() {
        let result = CardParser.extractCardNumber(from: ["4111 1111 1111 1111"])
        XCTAssertEqual(result, "4111 1111 1111 1111")
    }

    func test_cardNumber_spacedMastercard() {
        let result = CardParser.extractCardNumber(from: ["5500 0000 0000 0004"])
        XCTAssertEqual(result, "5500 0000 0000 0004")
    }

    func test_cardNumber_spacedAmex() {
        let result = CardParser.extractCardNumber(from: ["3714 496353 98431"])
        XCTAssertEqual(result, "3714 496353 98431")
    }

    func test_cardNumber_compactDigits() {
        let result = CardParser.extractCardNumber(from: ["4111111111111111"])
        XCTAssertEqual(result, "4111 1111 1111 1111")
    }

    func test_cardNumber_acrossObservations() {
        // OCR may split the number across observations — joined fallback should find it
        let result = CardParser.extractCardNumber(from: ["4111", "1111", "1111 1111"])
        XCTAssertEqual(result, "4111 1111 1111 1111")
    }

    func test_cardNumber_invalidLuhn_returnsNil() {
        XCTAssertNil(CardParser.extractCardNumber(from: ["4111 1111 1111 1112"]))
    }

    func test_cardNumber_notInObservations_returnsNil() {
        XCTAssertNil(CardParser.extractCardNumber(from: ["VALID THRU", "12/26"]))
    }

    func test_cardNumber_formatsAmex() {
        // Compact Amex
        let result = CardParser.extractCardNumber(from: ["371449635398431"])
        XCTAssertEqual(result, "3714 496353 98431")
    }

    // MARK: - Expiry date

    func test_expiry_slashFormat() {
        let result = CardParser.extractExpiryDate(from: ["VALID THRU 12/26"])
        XCTAssertEqual(result, "12/26")
    }

    func test_expiry_dashFormat() {
        let result = CardParser.extractExpiryDate(from: ["09-28"])
        XCTAssertEqual(result, "09-28")
    }

    func test_expiry_fourDigitYear() {
        let result = CardParser.extractExpiryDate(from: ["03/2027"])
        XCTAssertEqual(result, "03/2027")
    }

    func test_expiry_invalidMonth_returnsNil() {
        XCTAssertNil(CardParser.extractExpiryDate(from: ["13/26"]))
        XCTAssertNil(CardParser.extractExpiryDate(from: ["00/26"]))
    }

    func test_expiry_notPresent_returnsNil() {
        XCTAssertNil(CardParser.extractExpiryDate(from: ["JOHN DOE", "4111 1111 1111 1111"]))
    }

    // MARK: - CVV

    func test_cvv_labeledSameObservation() {
        XCTAssertEqual(CardParser.extractCVV(from: ["CVV 123"]), "123")
        XCTAssertEqual(CardParser.extractCVV(from: ["CVC: 456"]), "456")
        XCTAssertEqual(CardParser.extractCVV(from: ["CID 7890"]), "7890")
        XCTAssertEqual(CardParser.extractCVV(from: ["CSC 321"]), "321")
    }

    func test_cvv_labelAdjacentObservation() {
        XCTAssertEqual(CardParser.extractCVV(from: ["CVV2", "737"]), "737")
    }

    func test_cvv_standaloneFallback() {
        XCTAssertEqual(CardParser.extractCVV(from: ["737"]), "737")
    }

    func test_cvv_doesNotMatchExpiry() {
        // "07" starts like an expiry month — the fallback should not treat the expiry itself as CVV
        XCTAssertNil(CardParser.extractCVV(from: ["07/28"]))
    }

    func test_cvv_notPresent_returnsNil() {
        XCTAssertNil(CardParser.extractCVV(from: ["4111 1111 1111 1111", "12/26"]))
    }

    // MARK: - CardScanResult

    func test_maskedCardNumber_16digits() {
        let result = CardScanResult(cardNumber: "4111 1111 1111 1111", expiryDate: nil)
        XCTAssertEqual(result.maskedCardNumber, "•••• •••• •••• 1111")
    }

    func test_maskedCardNumber_15digits() {
        // Amex 4-6-5: last group is 5 digits, so last 4 visible = "•8431"
        let result = CardScanResult(cardNumber: "3714 496353 98431", expiryDate: nil)
        XCTAssertEqual(result.maskedCardNumber, "•••• •••••• •8431")
    }

    func test_maskedCardNumber_shortInput() {
        let result = CardScanResult(cardNumber: "123", expiryDate: nil)
        XCTAssertEqual(result.maskedCardNumber, "123")
    }
}
