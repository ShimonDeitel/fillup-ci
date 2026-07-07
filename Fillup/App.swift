import SwiftUI

@main
struct FillupApp: App {
    @StateObject private var store = Store()
    @StateObject private var purchases = PurchaseManager()
    @AppStorage("fillup_haptics_enabled") private var hapticsEnabled: Bool = true

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .environmentObject(purchases)
                .onAppear {
                    Haptics.enabled = hapticsEnabled
                }
        }
    }
}

/// Detects device shake gestures and, when Pro + the setting is enabled,
/// plays a short jingling haptic pattern (a burst of light impacts) as a
/// stand-in for the physical sound of coins rattling in a jar. This is the
/// quirky Pro bonus micro-interaction — implemented purely with
/// UIKit motion events + Core Haptics-free UIImpactFeedbackGenerator bursts,
/// no external assets needed.
extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        super.motionEnded(motion, with: event)
        guard motion == .motionShake else { return }
        NotificationCenter.default.post(name: .fillupShakeDetected, object: nil)
    }
}

extension Notification.Name {
    static let fillupShakeDetected = Notification.Name("fillupShakeDetected")
}

enum CoinJingle {
    static func play() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        let delays: [Double] = [0, 0.08, 0.15, 0.24, 0.30, 0.40]
        for delay in delays {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                generator.impactOccurred(intensity: Double.random(in: 0.5...1.0))
            }
        }
    }
}
