import Foundation

public protocol CardScanDelegate: AnyObject {
    func cardScanDidComplete(result: CardScanResult)
    func cardScanDidFail(error: CardScanError)
    func cardScanDidCancel()
}
