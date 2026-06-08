import Vision
import AVFoundation
import CoreMedia

final class TextRecognizer {

    var onTextsRecognized: (([String]) -> Void)?

    private var isRunning = false

    private lazy var textRequest: VNRecognizeTextRequest = {
        let request = VNRecognizeTextRequest { [weak self] request, _ in
            defer { self?.isRunning = false }
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            let texts = observations.compactMap { obs -> String? in
                guard let top = obs.topCandidates(1).first else { return nil }
                return top.string
            }
            guard !texts.isEmpty else { return }
            self?.onTextsRecognized?(texts)
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        return request
    }()

    func process(sampleBuffer: CMSampleBuffer) {
        guard !isRunning else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        isRunning = true
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([textRequest])
        } catch {
            isRunning = false
        }
    }
}
