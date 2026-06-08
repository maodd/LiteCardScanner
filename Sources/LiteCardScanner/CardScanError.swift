import Foundation

public enum CardScanError: LocalizedError {
    case cameraPermissionDenied
    case cameraUnavailable

    public var errorDescription: String? {
        switch self {
        case .cameraPermissionDenied:
            return "Camera access was denied. Please enable it in Settings."
        case .cameraUnavailable:
            return "The camera is unavailable on this device."
        }
    }
}
