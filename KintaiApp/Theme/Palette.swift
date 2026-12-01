import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// カラーパレット（#161616 / #FAF7F1 / #F3D77D）
enum Palette {
    static let ink = Color(hex: 0x161616)
    static let ivory = Color(hex: 0xFAF7F1)
    static let butter = Color(hex: 0xF3D77D)

    static let butterDeep = Color(hex: 0xECC254)
    static let butterSoft = Color(hex: 0xF7E5AA)
    static let butterPale = Color(hex: 0xFCF0CB)
    static let card = Color(hex: 0xFFFEFB)
    static let chip = Color(hex: 0xEFEBE3)
    static let track = Color(hex: 0xECE7DD)
    static let line = Color(hex: 0xE8E2D6)
    static let subText = Color(hex: 0x77716A)
    static let gray = Color(hex: 0xB9B4AA)
    static let danger = Color(hex: 0xD2544C)
}

/// テーマカラー（ヘッダーの色）
enum AppTheme: String, CaseIterable, Identifiable {
    case black
    case ivory
    case butter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .black: return "ブラック"
        case .ivory: return "アイボリー"
        case .butter: return "バターイエロー"
        }
    }

    var note: String? { self == .black ? "（標準）" : nil }

    var headerBackground: Color {
        switch self {
        case .black: return Palette.ink
        case .ivory: return Color(hex: 0xE8E2D6)
        case .butter: return Palette.butter
        }
    }

    var headerForeground: Color { self == .black ? .white : Palette.ink }

    var swatch: Color {
        switch self {
        case .black: return Palette.ink
        case .ivory: return Palette.ivory
        case .butter: return Palette.butter
        }
    }
}

/// UserDefaults のキー
enum StorageKey {
    static let theme = "appTheme"
    static let monthlyIncomeGoal = "monthlyIncomeGoal"
    static let annualIncomeGoal = "annualIncomeGoal"
    static let deductionRate = "deductionRate"
    static let profileName = "profileName"
    static let profileEmail = "profileEmail"
    static let profileImage = "profileImage"
    static let lastPaydayCelebration = "lastPaydayCelebration"
    static let paydayNotification = "paydayNotification"
    static let breakDefaultZeroMigrated = "breakDefaultZeroMigrated"
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}

extension ShiftKind {
    var symbol: String {
        switch self {
        case .day: return "sun.max.fill"
        case .night: return "moon.fill"
        case .holiday: return "star.fill"
        case .off: return "cup.and.saucer.fill"
        }
    }

    var tint: Color {
        switch self {
        case .day: return Color(hex: 0xF2B84B)
        case .night: return Palette.butterDeep
        case .holiday: return Palette.ink
        case .off: return Palette.gray
        }
    }

    /// カレンダーの丸ドット
    var dotColor: Color {
        switch self {
        case .day: return Palette.butterSoft
        case .night: return Palette.butterDeep
        case .holiday: return Palette.ink
        case .off: return Palette.gray
        }
    }
}

extension Int {
    /// ¥464,000
    var yen: String {
        "¥" + self.formatted(.number.locale(Locale(identifier: "ja_JP")))
    }
}

extension Double {
    /// 92.8%
    var percentText: String { String(format: "%.1f%%", self * 100) }
}
