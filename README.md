# LiteCardScanner

A lightweight iOS library for scanning payment cards using the device camera. Built entirely on Apple's Vision framework — no third-party dependencies.

## Demo

<div align="center">
  <video src="Assets/demo.mp4" autoplay loop muted playsinline width="260"></video>
</div>

## Why another Card Scanner?

Apple doesn't provide a public Card Scan API. Stripe and Braintree do ship card scanning, but it's bundled inside their full payment SDKs — too heavy to pull in just for camera OCR. LiteCardScanner gives you that one feature as a standalone, zero-dependency Swift package.

## Features

- Live camera feed with a card-shaped overlay guide
- Card number detection with Luhn validation (Visa, Mastercard, Amex, Discover)
- Expiry date extraction
- Optional CVV extraction (labeled CVV/CVC/CID text or isolated digits)
- Success haptic feedback and chime
- Zero external dependencies — Vision + AVFoundation only
- Swift Package Manager

## Requirements

| | Minimum |
|---|---|
| iOS | 15.0 |
| Swift | 5.9 |
| Xcode | 15.0 |

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies**, enter the repository URL, and add `LiteCardScanner` to your target.

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/your-org/LiteCardScanner", from: "1.0.0")
],
targets: [
    .target(name: "YourApp", dependencies: ["LiteCardScanner"])
]
```

## Setup

Add `NSCameraUsageDescription` to your `Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required to scan your payment card.</string>
```

## Usage

### Basic (card number + expiry)

```swift
import LiteCardScanner

let scanner = CardScanViewController()
scanner.delegate = self
present(scanner, animated: true)
```

### With configuration

```swift
let config = CardScanConfiguration(
    scanExpiryDate: true,
    scanCVV: false,
    instructionText: "Hold your card steady inside the frame"
)
let scanner = CardScanViewController(configuration: config)
scanner.delegate = self
present(scanner, animated: true)
```

### Handling results

```swift
extension YourViewController: CardScanDelegate {

    func cardScanDidComplete(result: CardScanResult) {
        print(result.cardNumber)        // "4111 1111 1111 1111"
        print(result.maskedCardNumber)  // "•••• •••• •••• 1111"
        print(result.expiryDate ?? "")  // "12/26"
        print(result.cvv ?? "")         // "123"
    }

    func cardScanDidFail(error: CardScanError) {
        print(error.localizedDescription)
    }

    func cardScanDidCancel() { }
}
```

## Configuration

```swift
public struct CardScanConfiguration {
    /// Require expiry date before completing. Default: true
    var scanExpiryDate: Bool

    /// Require CVV before completing. Default: false
    /// CVV is on the back of Visa/MC — set instructionText to ask the user to flip the card.
    /// Amex prints the 4-digit CID on the front and is captured in the same pass.
    var scanCVV: Bool

    /// Text shown inside the card frame overlay.
    var instructionText: String
}
```

## Result

```swift
public struct CardScanResult {
    let cardNumber: String       // Formatted: "4111 1111 1111 1111"
    let expiryDate: String?      // Format: "MM/YY" or "MM/YYYY"
    let cvv: String?             // 3 digits (Visa/MC) or 4 digits (Amex)

    var maskedCardNumber: String // "•••• •••• •••• 1111"
}
```

## How it works

1. `AVCaptureSession` streams 1080p frames from the back camera.
2. Each frame is passed to `VNRecognizeTextRequest` (Vision OCR, accurate mode).
3. `CardParser` scans the recognized text observations:
   - **Card number** — matched against 4 regex patterns, filtered by Luhn checksum.
   - **Expiry** — regex `MM/YY` or `MM/YYYY`.
   - **CVV** — labeled detection first (`CVV 123`, `CVC: 456`), then adjacent-observation proximity, then isolated 3-digit fallback.
4. Once all required fields are found, the border flashes green, haptic feedback fires, and the delegate is called.

## CVV notes

Most cards (Visa, Mastercard) print the CVV on the **back**. If `scanCVV: true`, present the scanner twice — once for the front and once for the back — or instruct the user to flip the card and re-scan. American Express prints a 4-digit CID on the **front**, so it is captured in a single pass.

## License

MIT
