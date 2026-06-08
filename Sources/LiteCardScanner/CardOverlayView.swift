import UIKit

final class CardOverlayView: UIView {

    // MARK: - Subviews

    private let dimLayer = CAShapeLayer()
    private let borderLayer = CAShapeLayer()
    private let instructionLabel = UILabel()

    // MARK: - Configuration

    var instructionText: String = "" {
        didSet { instructionLabel.text = instructionText }
    }

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        drawOverlay()
    }

    // MARK: - Public

    func showSuccess() {
        let animation = CABasicAnimation(keyPath: "strokeColor")
        animation.fromValue = UIColor.white.cgColor
        animation.toValue = UIColor.systemGreen.cgColor
        animation.duration = 0.25
        animation.fillMode = .forwards
        animation.isRemovedOnCompletion = false
        borderLayer.add(animation, forKey: "successStroke")
    }

    func resetBorder() {
        borderLayer.removeAnimation(forKey: "successStroke")
    }

    // MARK: - Private

    private func setup() {
        backgroundColor = .clear
        isUserInteractionEnabled = false

        layer.addSublayer(dimLayer)
        layer.addSublayer(borderLayer)

        instructionLabel.textColor = .white
        instructionLabel.font = .systemFont(ofSize: 15, weight: .medium)
        instructionLabel.textAlignment = .center
        instructionLabel.numberOfLines = 0
        instructionLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(instructionLabel)

        NSLayoutConstraint.activate([
            instructionLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            instructionLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -48),
            instructionLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 32),
            instructionLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -32),
        ])
    }

    private func drawOverlay() {
        let card = cardRect

        // Dimmed background with card-shaped cutout
        let full = UIBezierPath(rect: bounds)
        let cutout = UIBezierPath(roundedRect: card, cornerRadius: 12)
        full.append(cutout)
        full.usesEvenOddFillRule = true

        dimLayer.path = full.cgPath
        dimLayer.fillRule = .evenOdd
        dimLayer.fillColor = UIColor.black.withAlphaComponent(0.55).cgColor

        // Card border
        borderLayer.path = UIBezierPath(roundedRect: card, cornerRadius: 12).cgPath
        borderLayer.strokeColor = UIColor.white.cgColor
        borderLayer.fillColor = UIColor.clear.cgColor
        borderLayer.lineWidth = 2
    }

    private var cardRect: CGRect {
        let margin: CGFloat = 20
        let width = bounds.width - margin * 2
        let height = width / 1.586  // ISO/IEC 7810 ID-1 aspect ratio
        return CGRect(
            x: margin,
            y: (bounds.height - height) / 2,
            width: width,
            height: height
        )
    }
}
