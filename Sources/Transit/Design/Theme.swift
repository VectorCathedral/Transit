import SwiftUI
import UIKit

/// Every colour in the app. Each one has a light and a dark version.
enum Theme {
    static let background = adaptive(light: 0xF8F9FB, dark: 0x0B0F17)
    static let card = adaptive(light: 0xFFFFFF, dark: 0x161C28)
    static let ink = adaptive(light: 0x101828, dark: 0xF4F6FA)
    static let onInk = adaptive(light: 0xFFFFFF, dark: 0x101828)
    static let secondary = adaptive(light: 0x475467, dark: 0xB6BFCD)
    static let tertiary = adaptive(light: 0x667085, dark: 0x8E99AB)
    static let rule = adaptive(light: 0xEAECF0, dark: 0x273041)
    static let fill = adaptive(light: 0xF2F4F7, dark: 0x212938)
    static let hero = adaptive(light: 0x101828, dark: 0x1E2838)
    static let late = adaptive(light: 0xB42318, dark: 0xFF9A90)
    static let onTime = adaptive(light: 0x067647, dark: 0x5BD39B)

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension LineID {
    var color: Color { Self.colors[self] ?? .gray }

    /// The official map colours. Brown is lightened in dark mode so it stays visible.
    private static let colors: [LineID: Color] = [
        .southern: Theme.adaptive(light: 0xED1C24, dark: 0xED1C24),
        .capeFlats: Theme.adaptive(light: 0x8B5A47, dark: 0xB9836C),
        .central: Theme.adaptive(light: 0x00AEEF, dark: 0x00AEEF),
        .northern: Theme.adaptive(light: 0x00A651, dark: 0x00A651),
        .outer: Theme.adaptive(light: 0xA6CE39, dark: 0xA6CE39),
    ]

    /// The arrow on top of the line colour. Lime is too pale for white.
    var arrowColor: Color {
        self == .outer ? Color(uiColor: UIColor(hex: 0x101828)) : .white
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    /// The white rounded panel used on the Lines and Trip screens.
    func cardStyle(radius: CGFloat = 18) -> some View {
        background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.rule, lineWidth: 1)
            }
    }
}
