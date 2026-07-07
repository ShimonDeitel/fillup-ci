import SwiftUI

/// Fillup's identity: a sea-glass jar on a warm clay-pot backdrop. Distinct
/// from every sibling app — no cream/ink-navy/amber, no soil-brown/sage, no
/// charcoal/volt-yellow, no deep-teal/coral, no deep-plum/gold, no
/// indigo-night/periwinkle, no evergreen/berry-red/gold. The signature visual
/// is a literal liquid-fill level inside a jar silhouette, rendered with flat
/// vector shapes and a wobbling meniscus — never a gradient bar chart.
enum FUTheme {
    static let backdrop = Color(red: 0.976, green: 0.937, blue: 0.874)   // warm unglazed clay
    static let surface = Color(red: 0.996, green: 0.973, blue: 0.933)
    static let surfaceRaised = Color.white
    static let ink = Color(red: 0.212, green: 0.176, blue: 0.129)        // deep terracotta-brown
    static let inkFaded = Color(red: 0.212, green: 0.176, blue: 0.129).opacity(0.55)
    static let rule = Color(red: 0.212, green: 0.176, blue: 0.129).opacity(0.12)

    // Jar glass: cool sea-glass green rim/silhouette.
    static let glassRim = Color(red: 0.427, green: 0.545, blue: 0.494)
    static let glassShadow = Color(red: 0.427, green: 0.545, blue: 0.494).opacity(0.28)

    // Fill liquid: warm coin-copper gradient-free flat tone, deepens with progress.
    static let coinLow = Color(red: 0.827, green: 0.596, blue: 0.353)
    static let coinMid = Color(red: 0.741, green: 0.451, blue: 0.235)
    static let coinFull = Color(red: 0.596, green: 0.325, blue: 0.161)

    static let accentClay = Color(red: 0.788, green: 0.373, blue: 0.239)  // terracotta accent
    static let mint = Color(red: 0.365, green: 0.596, blue: 0.522)

    static let warning = Color(red: 0.788, green: 0.373, blue: 0.239)
    static let danger = Color(red: 0.706, green: 0.263, blue: 0.220)

    static let displayFont = Font.system(size: 44, weight: .bold, design: .rounded)
    static let titleFont = Font.system(.title2, design: .rounded).weight(.bold)
    static let headlineFont = Font.system(.headline, design: .rounded).weight(.semibold)

    /// Fill color deepens continuously from coinLow -> coinMid -> coinFull as
    /// progress toward the goal increases.
    static func fillColor(progress: Double) -> Color {
        let p = min(1, max(0, progress))
        if p < 0.5 {
            return lerp(coinLow, coinMid, p / 0.5)
        } else {
            return lerp(coinMid, coinFull, (p - 0.5) / 0.5)
        }
    }

    private static func lerp(_ a: Color, _ b: Color, _ t: Double) -> Color {
        let t = min(1, max(0, t))
        let ac = UIColor(a).rgba
        let bc = UIColor(b).rgba
        return Color(
            red: ac.r + (bc.r - ac.r) * t,
            green: ac.g + (bc.g - ac.g) * t,
            blue: ac.b + (bc.b - ac.b) * t
        )
    }
}

private extension UIColor {
    var rgba: (r: Double, g: Double, b: Double, a: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b), Double(a))
    }
}

struct DismissKeyboardOnTap: ViewModifier {
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            TapGesture().onEnded {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            }
        )
    }
}

extension View {
    func dismissKeyboardOnTap() -> some View {
        modifier(DismissKeyboardOnTap())
    }
}

enum Haptics {
    static var enabled: Bool = true

    static func light() {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
