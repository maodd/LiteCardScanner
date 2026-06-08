import Foundation

public struct CardScanConfiguration {
    /// Whether to also scan for the expiry date before completing.
    public var scanExpiryDate: Bool
    /// Whether to also scan for the CVV before completing.
    /// CVV is on the back of most cards (Visa/MC) — set a suitable `instructionText`
    /// asking the user to flip if needed. Amex prints the 4-digit CID on the front.
    public var scanCVV: Bool
    /// Instruction shown inside the overlay frame.
    public var instructionText: String

    public init(
        scanExpiryDate: Bool = true,
        scanCVV: Bool = false,
        instructionText: String = "Position your card within the frame"
    ) {
        self.scanExpiryDate = scanExpiryDate
        self.scanCVV = scanCVV
        self.instructionText = instructionText
    }

    public static let `default` = CardScanConfiguration()
}
