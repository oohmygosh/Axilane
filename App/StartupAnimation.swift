import UIKit

/// Scene-bound visual overlay. Never becomes key or blocks the receiver.
final class StartupAnimation {
    private var overlay: UIWindow?
    private var completion: (() -> Void)?

    func show(in scene: UIWindowScene, completion: @escaping () -> Void) {
        guard overlay == nil else { return }
        self.completion = completion
        let background = UIColor(named: "LaunchBackground") ?? UIColor(red: 21/255, green: 29/255, blue: 32/255, alpha: 1)
        let ink = UIColor(red: 239/255, green: 244/255, blue: 241/255, alpha: 1)
        let controller = UIViewController()
        let surface = controller.view!
        surface.backgroundColor = background
        surface.isUserInteractionEnabled = false
        surface.accessibilityElementsHidden = true

        let symbol = UIImageView(image: UIImage(named: "BrandMark"))
        symbol.contentMode = .scaleAspectFit
        symbol.translatesAutoresizingMaskIntoConstraints = false
        surface.addSubview(symbol)
        let name = UILabel()
        name.translatesAutoresizingMaskIntoConstraints = false
        name.text = "MotoLink"
        name.font = UIFontMetrics(forTextStyle: .headline).scaledFont(for: .systemFont(ofSize: 21, weight: .semibold))
        name.adjustsFontForContentSizeCategory = true
        name.textColor = ink
        name.textAlignment = .center
        surface.addSubview(name)
        NSLayoutConstraint.activate([
            symbol.widthAnchor.constraint(equalToConstant: 152),
            symbol.heightAnchor.constraint(equalTo: symbol.widthAnchor),
            symbol.centerXAnchor.constraint(equalTo: surface.centerXAnchor),
            symbol.centerYAnchor.constraint(equalTo: surface.centerYAnchor, constant: -34),
            name.centerXAnchor.constraint(equalTo: symbol.centerXAnchor),
            name.topAnchor.constraint(equalTo: symbol.bottomAnchor, constant: 16),
            name.leadingAnchor.constraint(greaterThanOrEqualTo: surface.leadingAnchor, constant: 12),
            name.trailingAnchor.constraint(lessThanOrEqualTo: surface.trailingAnchor, constant: -12)
        ])
        let window = UIWindow(windowScene: scene)
        window.frame = scene.coordinateSpace.bounds
        window.backgroundColor = background
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
        window.isUserInteractionEnabled = false
        window.accessibilityElementsHidden = true
        window.rootViewController = controller
        overlay = window
        window.isHidden = false
        window.layoutIfNeeded()
        surface.layoutIfNeeded()

        // Set the pre-animation state before the overlay's first rendered frame so the
        // mark never flashes at full size, and the sequence is visible after the
        // system launch screen hands off.
        name.alpha = 0
        if UIAccessibility.isReduceMotionEnabled {
            // Static lockup, but held long enough to be seen. No transform or opacity choreography.
            name.alpha = 1
            dismiss(window, after: 0.6, duration: 0.25)
            return
        }
        symbol.alpha = 0
        symbol.transform = CGAffineTransform(scaleX: 0.86, y: 0.86)
        name.transform = CGAffineTransform(translationX: 0, y: 8)
        window.layoutIfNeeded()

        // The MotoLink mark settles in first, then the wordmark rises beneath it.
        UIView.animate(withDuration: 0.42, delay: 0.04, usingSpringWithDamping: 0.82,
                       initialSpringVelocity: 0.6,
                       options: [.curveEaseOut, .allowUserInteraction]) {
            symbol.alpha = 1
            symbol.transform = .identity
        }
        UIView.animate(withDuration: 0.3, delay: 0.3, options: [.curveEaseOut, .allowUserInteraction]) {
            name.alpha = 1
            name.transform = .identity
        }
        dismiss(window, after: 1.15, duration: 0.3)
    }

    private func dismiss(_ window: UIWindow, after delay: TimeInterval, duration: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak window] in
            guard let self, let window, self.overlay === window else { return }
            UIView.animate(withDuration: duration, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
                window.alpha = 0
            } completion: { [weak self, weak window] _ in
                guard let self, let window, self.overlay === window else { return }
                self.cancel()
            }
        }
    }

    func cancel() {
        guard let window = overlay else { return }
        overlay = nil
        window.isHidden = true
        window.layer.removeAllAnimations()
        window.rootViewController = nil
        let callback = completion
        completion = nil
        callback?()
    }
}
