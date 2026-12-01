import Foundation

/// 給与形態（勤務先ごとに設定）
enum PayType: String, Codable, CaseIterable, Identifiable {
    case hourly
    case daily
    case monthly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hourly: return "時給"
        case .daily: return "日給"
        case .monthly: return "月給"
        }
    }
}

/// 勤務区分の種類
enum ShiftKind: String, Codable, CaseIterable, Identifiable {
    case day
    case night
    case holiday
    case off

    var id: String { rawValue }

    var label: String {
        switch self {
        case .day: return "日勤"
        case .night: return "夜勤"
        case .holiday: return "休日出勤"
        case .off: return "休み"
        }
    }
}

/// 交通費の支給方法
enum TransportMode: String, Codable, CaseIterable, Identifiable {
    case disabled
    case perDay
    case perMonth

    var id: String { rawValue }

    var label: String {
        switch self {
        case .disabled: return "なし"
        case .perDay: return "1日あたり"
        case .perMonth: return "月額固定"
        }
    }
}
