import UIKit
import LiteCardScanner

final class ViewController: UIViewController {

    // MARK: - Subviews

    private let scanButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Scan Card"
        config.image = UIImage(systemName: "camera.fill")
        config.imagePadding = 8
        config.cornerStyle = .large
        config.baseBackgroundColor = .systemBlue
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let cardView: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        v.layer.cornerCurve = .continuous
        v.translatesAutoresizingMaskIntoConstraints = false
        v.isHidden = true
        return v
    }()

    private let numberLabel: UILabel = {
        let l = UILabel()
        l.font = .monospacedSystemFont(ofSize: 22, weight: .medium)
        l.adjustsFontSizeToFitWidth = true
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let expiryLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let cvvLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let nameLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "LiteCardScanner"
        view.backgroundColor = .systemBackground
        setupLayout()
    }

    // MARK: - Layout

    private func setupLayout() {
        scanButton.addTarget(self, action: #selector(scanTapped), for: .touchUpInside)
        view.addSubview(scanButton)
        view.addSubview(cardView)
        cardView.addSubview(numberLabel)
        cardView.addSubview(nameLabel)
        nameLabel.isHidden = true // TODO: display it when debugging or feature fully working/tested.
        cardView.addSubview(expiryLabel)
        cardView.addSubview(cvvLabel)

        NSLayoutConstraint.activate([
            scanButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            scanButton.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            scanButton.widthAnchor.constraint(equalToConstant: 200),
            scanButton.heightAnchor.constraint(equalToConstant: 52),

            cardView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 32),
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            numberLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 20),
            numberLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            numberLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),

            nameLabel.topAnchor.constraint(equalTo: numberLabel.bottomAnchor, constant: 8),
            nameLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            nameLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),

            expiryLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            expiryLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            expiryLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),

            cvvLabel.topAnchor.constraint(equalTo: expiryLabel.bottomAnchor, constant: 4),
            cvvLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            cvvLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),
            cvvLabel.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -20),
        ])
    }

    // MARK: - Actions

    @objc private func scanTapped() {
        let config = CardScanConfiguration(
            scanExpiryDate: true,
            scanCVV: true,
            instructionText: "Hold your card steady inside the frame"
        )
        let scanner = CardScanViewController(configuration: config)
        scanner.delegate = self
        present(scanner, animated: true)
    }

    private func showResult(_ result: CardScanResult) {
        numberLabel.text = result.maskedCardNumber
        nameLabel.text = result.cardholderName ?? "Name not detected"
        expiryLabel.text = result.expiryDate.map { "Expires \($0)" } ?? "Expiry not detected"
        cvvLabel.text = result.cvv.map { _ in "CVV •••" } ?? "CVV not detected"
        cardView.isHidden = false
    }
}

// MARK: - CardScanDelegate

extension ViewController: CardScanDelegate {

    func cardScanDidComplete(result: CardScanResult) {
        showResult(result)
    }

    func cardScanDidFail(error: CardScanError) {
        let alert = UIAlertController(
            title: "Scan Failed",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    func cardScanDidCancel() {
        // No-op for the demo
    }
}
