import UIKit

/// A non-key, non-interactive overlay tied to the active scene. The receiver
/// remains running underneath; no sleep, blocking work or networking is used.
final class StartupAnimation {
    private var overlay: UIWindow?
    private var completion: (() -> Void)?

    func show(in scene: UIWindowScene, completion: @escaping () -> Void) {
        guard overlay == nil else { return }
        self.completion = completion
        let background = UIColor(red: 17/255, green: 19/255, blue: 21/255, alpha: 1)
        let controller = UIViewController()
        let surface = controller.view!
        surface.backgroundColor = background
        surface.accessibilityElementsHidden = true
        surface.isUserInteractionEnabled = false

        let mark = UIImageView(image: UIImage(named: "BrandMark"))
        mark.contentMode = .scaleAspectFit
        mark.translatesAutoresizingMaskIntoConstraints = false
        let name = UILabel()
        name.text = "CarWithin"
        name.textColor = .white
        name.font = .systemFont(ofSize: 30, weight: .semibold)
        name.textAlignment = .center
        let accent = UIView()
        accent.backgroundColor = UIColor(red: 217/255, green: 250/255, blue: 57/255, alpha: 1)
        accent.translatesAutoresizingMaskIntoConstraints = false
        let stack = UIStackView(arrangedSubviews: [mark, name, accent])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.setCustomSpacing(20, after: name)
        stack.translatesAutoresizingMaskIntoConstraints = false
        surface.addSubview(stack)
        NSLayoutConstraint.activate([
            mark.widthAnchor.constraint(equalToConstant: 166),
            mark.heightAnchor.constraint(equalTo: mark.widthAnchor),
            accent.widthAnchor.constraint(equalToConstant: 32),
            accent.heightAnchor.constraint(equalToConstant: 3),
            stack.centerXAnchor.constraint(equalTo: surface.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: surface.centerYAnchor)
        ])

        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        // The mark is visible from the first frame, even before motion begins.
        if !reduceMotion {
            mark.alpha = 0.8
            mark.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
            name.alpha = 0
            name.transform = CGAffineTransform(translationX: 0, y: 8)
            accent.alpha = 0
            accent.transform = CGAffineTransform(scaleX: 0.12, y: 1)
        }
        let window = UIWindow(windowScene: scene)
        window.frame = scene.coordinateSpace.bounds
        window.backgroundColor = background
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
        window.isUserInteractionEnabled = false
        window.accessibilityElementsHidden = true
        window.rootViewController = controller
        overlay = window
        window.isHidden = false // Do not make the overlay key.
        window.layoutIfNeeded()
        surface.layoutIfNeeded()

        // Leave a visible first frame before animation; keep the completed lockup
        // on screen, instead of letting it disappear during the launch transition.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self, weak window] in
            guard let self, let window, self.overlay === window else { return }
            if reduceMotion {
                self.dismiss(window, after: 1.35)
                return
            }
            UIView.animateKeyframes(withDuration: 0.72, delay: 0, options: [.calculationModeCubic, .allowUserInteraction]) {
                UIView.addKeyframe(withRelativeStartTime: 0, relativeDuration: 0.55) {
                    mark.alpha = 1; mark.transform = .identity
                }
                UIView.addKeyframe(withRelativeStartTime: 0.18, relativeDuration: 0.55) {
                    name.alpha = 1; name.transform = .identity
                }
                UIView.addKeyframe(withRelativeStartTime: 0.45, relativeDuration: 0.55) {
                    accent.alpha = 1; accent.transform = .identity
                }
            } completion: { [weak self, weak window] _ in
                guard let self, let window, self.overlay === window else { return }
                self.dismiss(window, after: 0.85)
            }
        }
    }

    private func dismiss(_ window: UIWindow, after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak window] in
            guard let self, let window, self.overlay === window else { return }
            UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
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
