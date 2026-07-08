import SwiftUI

struct AppColors {
    static let primary        = Color(hex: "#5856D6")
    static let primaryLight   = Color(hex: "#A7A6E9")
    static let success        = Color(hex: "#34C759")
    static let warning        = Color(hex: "#FF9500")

    static let text           = Color(light: Color(hex: "#1C1C1E"), dark: Color(hex: "#F2F2F7"))
    static let textSecondary  = Color(light: Color(hex: "#8E8E93"), dark: Color(hex: "#98989D"))
    static let border         = Color(light: Color(hex: "#E5E5EA"), dark: Color(hex: "#38383A"))
    static let cardBackground = Color(light: .white, dark: Color(hex: "#1C1C1E"))
    static let background     = Color(light: Color(hex: "#F2F2F7"), dark: Color(hex: "#000000"))

    static let cardShadow     = Color(light: Color.black.opacity(0.05), dark: Color.black.opacity(0.35))
    static let modalShadow    = Color(light: Color.black.opacity(0.18), dark: Color.black.opacity(0.5))
    static let scrim          = Color(light: Color.black.opacity(0.45), dark: Color.black.opacity(0.6))

    static let streakGradientStart = Color(light: Color(hex: "#FFF3E0"), dark: Color(hex: "#3D2E1F"))
    static let streakGradientEnd   = Color(light: Color(hex: "#FFE0B2"), dark: Color(hex: "#5C3D1E"))
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: .init(charactersIn: "#"))
        let scanner = Scanner(string: hex)
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }

    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
        #else
        self = light
        #endif
    }

    func toHexString() -> String {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        #else
        return "#8E8E93"
        #endif
    }
}

func formatMinutes(_ minutes: Int) -> String {
    let h = minutes / 60
    let m = minutes % 60
    if h > 0 && m > 0 { return "\(h)h \(m)m" }
    if h > 0 { return "\(h)h" }
    return "\(m)m"
}
