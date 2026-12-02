import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Receiver", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var startupAnimation: StartupAnimation?
    private var didPlayStartup = false

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        let navigation = UINavigationController(rootViewController: ReceiverViewController())
        CWNativeAppearance.apply(to: navigation.navigationBar)
        window.tintColor = .systemBlue
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        self.window = window
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        guard !didPlayStartup, let scene = scene as? UIWindowScene,
              let window, !window.isHidden else { return }
        // Do not start the animation clock while the system launch screen is visible.
        // Allow the first active frame of the receiver to be committed first.
        DispatchQueue.main.async { [weak self, weak scene] in
            guard let self, let scene, scene.activationState == .foregroundActive,
                  !self.didPlayStartup, let window = self.window, !window.isHidden else { return }
            self.didPlayStartup = true
            let animation = StartupAnimation()
            self.startupAnimation = animation
            animation.show(in: scene) { [weak self, weak animation] in
                guard let self, self.startupAnimation === animation else { return }
                self.startupAnimation = nil
            }
        }
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Never keep a launch overlay above the receiver during interruptions.
        startupAnimation?.cancel()
        startupAnimation = nil
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        startupAnimation?.cancel()
        startupAnimation = nil
    }
}

// Shared system appearance, available with the original iOS/Xcode deployment target.
enum CWNativeAppearance {
    static func apply(to bar: UINavigationBar) {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.tintColor = .systemBlue
    }
}
