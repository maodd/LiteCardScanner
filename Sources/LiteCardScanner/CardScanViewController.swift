import UIKit
import AVFoundation
import Vision

public final class CardScanViewController: UIViewController {

    // MARK: - Public

    public weak var delegate: CardScanDelegate?
    public let configuration: CardScanConfiguration

    // MARK: - Private

    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "com.litecardscanner.session", qos: .userInitiated)
    private let recognizerQueue = DispatchQueue(label: "com.litecardscanner.vision", qos: .userInitiated)

    private lazy var previewLayer = AVCaptureVideoPreviewLayer(session: session)
    private lazy var overlayView = CardOverlayView()
    private lazy var cancelButton = UIButton(type: .system)

    private let textRecognizer = TextRecognizer()

    private var detectedCardNumber: String?
    private var detectedExpiry: String?
    private var detectedCVV: String?
    private var detectedCardholderName: String?
    private var didComplete = false

    // MARK: - Init

    public init(configuration: CardScanConfiguration = .default) {
        self.configuration = configuration
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) {
        self.configuration = .default
        super.init(coder: coder)
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTextRecognizer()
        requestCameraAccess()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer.frame = view.bounds
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = .black

        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)

        overlayView.instructionText = configuration.instructionText
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlayView)

        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.setTitleColor(.white, for: .normal)
        cancelButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .regular)
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cancelButton)

        NSLayoutConstraint.activate([
            overlayView.topAnchor.constraint(equalTo: view.topAnchor),
            overlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            cancelButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            cancelButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])
    }

    private func setupTextRecognizer() {
        textRecognizer.onTextsRecognized = { [weak self] texts in
            guard let self, let texts = texts as? [String] else { return }
            self.handleRecognizedTexts(texts)
        }
    }

    private func requestCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCaptureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    self?.setupCaptureSession()
                } else {
                    DispatchQueue.main.async { self?.failWithError(.cameraPermissionDenied) }
                }
            }
        default:
            failWithError(.cameraPermissionDenied)
        }
    }

    private func setupCaptureSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }

            self.session.beginConfiguration()
            self.session.sessionPreset = .hd1920x1080

            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                let input = try? AVCaptureDeviceInput(device: device),
                self.session.canAddInput(input)
            else {
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.failWithError(.cameraUnavailable) }
                return
            }

            self.session.addInput(input)

            self.videoOutput.setSampleBufferDelegate(self, queue: self.recognizerQueue)
            self.videoOutput.alwaysDiscardsLateVideoFrames = true
            if self.session.canAddOutput(self.videoOutput) {
                self.session.addOutput(self.videoOutput)
            }

            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    // MARK: - Recognition

    private func handleRecognizedTexts(_ texts: [String]) {
        guard !didComplete else { return }

        if detectedCardNumber == nil {
            detectedCardNumber = CardParser.extractCardNumber(from: texts)
        }
        if configuration.scanExpiryDate, detectedExpiry == nil {
            detectedExpiry = CardParser.extractExpiryDate(from: texts)
        }
        if configuration.scanCVV, detectedCVV == nil {
            detectedCVV = CardParser.extractCVV(from: texts)
        }
        if detectedCardholderName == nil {
            detectedCardholderName = CardParser.extractCardholderName(from: texts)
        }

        let cardReady = detectedCardNumber != nil
        let expiryReady = !configuration.scanExpiryDate || detectedExpiry != nil
        let cvvReady = !configuration.scanCVV || detectedCVV != nil

        guard cardReady && expiryReady && cvvReady else { return }

        didComplete = true
        let result = CardScanResult(
            cardNumber: detectedCardNumber!,
            expiryDate: detectedExpiry,
            cvv: detectedCVV,
            cardholderName: detectedCardholderName
        )

        DispatchQueue.main.async { [weak self] in
            self?.overlayView.showSuccess()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.delegate?.cardScanDidComplete(result: result)
                self?.dismiss(animated: true)
            }
        }
    }

    // MARK: - Actions

    @objc private func cancelTapped() {
        delegate?.cardScanDidCancel()
        dismiss(animated: true)
    }

    private func failWithError(_ error: CardScanError) {
        delegate?.cardScanDidFail(error: error)
        dismiss(animated: true)
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CardScanViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        textRecognizer.process(sampleBuffer: sampleBuffer)
    }
}
