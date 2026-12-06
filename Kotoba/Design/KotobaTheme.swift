import SwiftUI
import UIKit

// Palette Hajime: carta bianca, inchiostro, viola del logo, blu, rosa, lime, arancio.
enum KotobaTheme {
    static let background = Color(light: 0xF7F6F4, dark: 0x111011)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let primaryText = Color(light: 0x111011, dark: 0xF7F6F4)
    static let secondaryText = Color(light: 0x6B6B6B, dark: 0xA3A3A3)
    static let action = Color(light: 0x6263EB, dark: 0xA6A7FF)
    static let correct = Color(light: 0x2E8B57, dark: 0x7ADFA0)
    static let review = Color(light: 0xE05A7D, dark: 0xF29BB0)
    static let border = Color(light: 0x111011, dark: 0x3A3A3A)

    static let accentBlue = Color(light: 0x466CFF, dark: 0x8FA5FF)
    static let accentPink = Color(light: 0xEE97BC, dark: 0xF4B8D0)
    static let accentLime = Color(light: 0xD8F36B, dark: 0xE6FFA0)
    static let accentLavender = Color(light: 0xECE6FF, dark: 0x3A3550)
    static let accentOrange = Color(light: 0xF16724, dark: 0xFF9A5E)

    static let grid: CGFloat = 8
    static let margin: CGFloat = 24
    static let cardRadius: CGFloat = 28
    static let cardShadow = Color.black.opacity(0.05)

    static func sans(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Inter", size: size, relativeTo: style)
    }

    static func japaneseSerif(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("NotoSerifJP-Regular", size: size, relativeTo: style)
    }

    static func mono(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("JetBrainsMono-Regular", size: size, relativeTo: style)
    }
}

// Movimento breve e sobrio: 0,25 s, ease-in-out, sempre rispettando Reduce Motion.
enum KotobaMotion {
    static let standard = Animation.easeInOut(duration: 0.25)

    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : standard
    }

    static func transition(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom))
    }
}

// Pressione leggerissima sulle superfici che si possono toccare.
struct KotobaPressStyle: ButtonStyle {
    var haptic: KotobaHaptics.Kind = .light
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    KotobaHaptics.play(haptic)
                }
            }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}

// Carta piatta, come il sito Hajime: niente gradienti, solo superficie e inchiostro.
struct KotobaBackground: View {
    var body: some View {
        KotobaTheme.background
            .ignoresSafeArea()
    }
}
