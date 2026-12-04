import UIKit
#if !targetEnvironment(macCatalyst)
import AppIntents

@available(iOS 16.0, *)
struct OpenAxilaneIntent: AppIntent {
    static let title: LocalizedStringResource = "打开 Axilane"
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        // Shortcuts brings the app forward. Projection follows its own settings.
        .result()
    }
}
#endif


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
    private weak var receiverController: ReceiverViewController?
    private var startupAnimation: StartupAnimation?
    private var didPlayStartup = false

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        let controller = ReceiverViewController()
        receiverController = controller
        let navigation = UINavigationController(rootViewController: controller)
        CWNativeAppearance.apply(to: navigation.navigationBar)
        window.tintColor = .instrumentTeal
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        self.window = window
        if let url = connectionOptions.urlContexts.first?.url { controller.handleProjectionURL(url) }
    }

    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {
        if let url = contexts.first?.url { receiverController?.handleProjectionURL(url) }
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
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .instrumentPanel
        appearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.tintColor = .instrumentTeal
    }
}

// Instrument surfaces follow system appearance; semantic warnings retain system colors.
extension UIColor {
    private static func instrumentColor(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }
    }
    static let instrumentTeal = instrumentColor(light: 0x00665F, dark: 0x71DFCB)
    static let instrumentCanvas = instrumentColor(light: 0xEDF2F0, dark: 0x101718)
    static let instrumentPanel = instrumentColor(light: 0xFFFFFF, dark: 0x1B2526)
    static let instrumentFill = instrumentColor(light: 0xDDEDE8, dark: 0x203635)
    static let instrumentOnTeal = instrumentColor(light: 0xFFFFFF, dark: 0x092B28)
}
