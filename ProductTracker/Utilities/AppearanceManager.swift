import SwiftUI
import Observation

enum AppAppearance: String, CaseIterable {
    case light
    case dark

    var colorScheme: ColorScheme {
        switch self {
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@Observable
final class AppearanceManager {
    private static let storageKey = "appAppearance"

    var appearance: AppAppearance {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: Self.storageKey)
        }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppAppearance(rawValue: raw) {
            appearance = saved
        } else {
            appearance = .light
        }
    }

    var colorScheme: ColorScheme {
        appearance.colorScheme
    }

    var isDarkMode: Bool {
        get { appearance == .dark }
        set { appearance = newValue ? .dark : .light }
    }
}
