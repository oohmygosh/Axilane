import UIKit

/// Scene-bound visual overlay. Never becomes key or blocks the receiver.
final class StartupAnimation {
    private var overlay: UIWindow?
    private var completion: (() -> Void)?

    func show(in scene: UIWindowScene, completion: @escaping () -> Void) {
        guard overlay == nil else { return }
        self.completion = completion
        let background = UIColor(red: 8/255, green: 14/255, blue: 20/255, alpha: 1)
        let ink = UIColor(red: 245/255, green: 245/255, blue: 247/255, alpha: 1)
        let controller = UIViewController()
        let surface = controller.view!
        surface.backgroundColor = background
        surface.isUserInteractionEnabled = false
        surface.accessibilityElementsHidden = true

        let symbol = UIView()
        symbol.translatesAutoresizingMaskIntoConstraints = false
        surface.addSubview(symbol)
        let name = UILabel()
        name.translatesAutoresizingMaskIntoConstraints = false
        name.text = "MotoLink"
        name.font = .systemFont(ofSize: 21, weight: .semibold)
        name.textColor = ink
        name.textAlignment = .center
        surface.addSubview(name)
        NSLayoutConstraint.activate([
            symbol.widthAnchor.constraint(equalToConstant: 108),
            symbol.heightAnchor.constraint(equalToConstant: 52),
            symbol.centerXAnchor.constraint(equalTo: surface.centerXAnchor),
            symbol.centerYAnchor.constraint(equalTo: surface.centerYAnchor),
            name.centerXAnchor.constraint(equalTo: symbol.centerXAnchor),
            name.topAnchor.constraint(equalTo: symbol.bottomAnchor, constant: 15),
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

        // Same original ML silhouette as the app icon. Vector edges stay sharp at any scale.
        let points: [CGPoint] = [
            .init(x: 16, y: 72), .init(x: 16, y: 28), .init(x: 27, y: 28),
            .init(x: 48, y: 49), .init(x: 69, y: 28), .init(x: 80, y: 28),
            .init(x: 80, y: 60), .init(x: 111, y: 60), .init(x: 111, y: 72),
            .init(x: 68, y: 72), .init(x: 68, y: 48), .init(x: 48, y: 68),
            .init(x: 28, y: 48), .init(x: 28, y: 72)
        ]
        let scale = min(symbol.bounds.width / 95, symbol.bounds.height / 44)
        func position(_ p: CGPoint) -> CGPoint {
            CGPoint(x: (p.x - 63.5) * scale + symbol.bounds.midX,
                    y: (p.y - 50) * scale + symbol.bounds.midY)
        }
        let path = UIBezierPath()
        path.move(to: position(points[0]))
        for p in points.dropFirst() { path.addLine(to: position(p)) }
        path.close()

        let fill = CAShapeLayer()
        fill.frame = symbol.bounds
        fill.path = path.cgPath
        fill.fillColor = ink.cgColor
        let outline = CAShapeLayer()
        outline.frame = symbol.bounds
        outline.path = path.cgPath
        outline.fillColor = UIColor.clear.cgColor
        outline.strokeColor = ink.cgColor
        outline.lineWidth = 0.85
        outline.lineJoin = .round
        symbol.layer.addSublayer(fill)
        symbol.layer.addSublayer(outline)

        if UIAccessibility.isReduceMotionEnabled {
            outline.isHidden = true
            dismiss(window, after: 0.38, duration: 0.15)
            return
        }
        name.alpha = 0
        fill.opacity = 0
        outline.strokeEnd = 1
        outline.opacity = 0
        let start = CACurrentMediaTime()
        func animate(_ layer: CALayer, key: String, from: CGFloat, to: CGFloat,
                     delay: CFTimeInterval, duration: CFTimeInterval, backwards: Bool = false) {
            let a = CABasicAnimation(keyPath: key)
            a.fromValue = from
            a.toValue = to
            a.beginTime = layer.convertTime(start, from: nil) + delay
            a.duration = duration
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            if backwards { a.fillMode = .backwards }
            layer.add(a, forKey: "launch." + key)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fill.opacity = 1
        outline.opacity = 0
        outline.strokeEnd = 1
        CATransaction.commit()
        // Brief contour reveal, then solid mark; no looping effects or artificial loading.
        animate(outline, key: "strokeEnd", from: 0.18, to: 1, delay: 0, duration: 0.30)
        let contour = CAKeyframeAnimation(keyPath: "opacity")
        contour.values = [0.35, 0.95, 0]
        contour.keyTimes = [0, 0.55, 1]
        contour.duration = 0.46
        contour.timingFunctions = [CAMediaTimingFunction(name: .easeOut),
                                   CAMediaTimingFunction(name: .easeIn)]
        outline.add(contour, forKey: "launch.opacity")
        animate(fill, key: "opacity", from: 0, to: 1, delay: 0.22, duration: 0.24, backwards: true)
        UIView.animate(withDuration: 0.24, delay: 0.38, options: [.curveEaseOut, .allowUserInteraction]) {
            name.alpha = 1
        }
        dismiss(window, after: 0.88, duration: 0.22)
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
