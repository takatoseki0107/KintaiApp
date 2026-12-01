import Foundation

// SwiftData に依存しない純粋な給与計算ロジック。XCTest から直接検証できる。

/// 1シフトに適用する給与ルール
struct PayRule: Equatable {
    var payType: PayType
    /// 日給 or 時給（給与形態による）
    var unitPay: Int
    var nightPremiumEnabled: Bool = false
    var nightPremiumRate: Double = 0.25
    var overtimeEnabled: Bool = false
    var overtimeRate: Double = 0.25
    /// 1日の法定労働時間（これを超えた分が残業）
    var overtimeThresholdMinutes: Int = 480
    var transportPerDay: Int = 0
}

/// 計算対象の1勤務
struct WorkEntry: Equatable {
    var start: Date
    var end: Date
    var breakMinutes: Int
    var kind: ShiftKind
    var categoryName: String
    var workplaceName: String
    var rule: PayRule
    var extraAllowance: Int = 0
}

/// 1勤務分の計算結果
struct ShiftPay: Equatable {
    var base: Int = 0
    var nightPremium: Int = 0
    var overtimePremium: Int = 0
    var allowance: Int = 0
    var transport: Int = 0
    var workedMinutes: Int = 0
    var nightMinutes: Int = 0
    var overtimeMinutes: Int = 0

    /// 額面（交通費を除く）
    var gross: Int { base + nightPremium + overtimePremium + allowance }
    /// 支給合計（交通費込み）
    var total: Int { gross + transport }

    static let zero = ShiftPay()
}

/// 月ごとに固定で支払われるもの
struct FixedPay: Equatable {
    var workplaceName: String
    var monthlySalary: Int = 0
    var allowance: Int = 0
    var transport: Int = 0
}

struct BonusEntry: Equatable {
    var workplaceName: String
    var amount: Int
}

/// 月間の集計結果
struct PaySummary: Equatable {
    var base = 0
    var nightPremium = 0
    var overtimePremium = 0
    var allowance = 0
    var monthlySalary = 0
    var bonus = 0
    /// 交通費（非課税の実費精算として額面とは分けて扱う）
    var transport = 0
    var workedMinutes = 0
    var counts: [ShiftKind: Int] = [:]
    var byCategory: [String: Int] = [:]
    var byWorkplace: [String: Int] = [:]

    /// 額面給与（交通費を除く）
    var gross: Int { base + nightPremium + overtimePremium + allowance + monthlySalary + bonus }
    /// 支給合計（交通費込み）
    var totalPayment: Int { gross + transport }

    func count(_ kind: ShiftKind) -> Int { counts[kind] ?? 0 }

    var workCount: Int {
        counts.filter { $0.key != .off }.values.reduce(0, +)
    }
}

enum PayrollCalculator {
    /// 拘束時間 − 休憩 = 実働（分）
    static func workedMinutes(start: Date, end: Date, breakMinutes: Int) -> Int {
        guard end > start else { return 0 }
        return max(0, Int(end.timeIntervalSince(start) / 60) - max(0, breakMinutes))
    }

    /// 22:00〜翌5:00 に含まれる分数（日付をまたぐ勤務に対応）
    static func nightMinutes(start: Date, end: Date, calendar: Calendar) -> Int {
        guard end > start else { return 0 }
        var total: TimeInterval = 0
        guard var day = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: start)) else { return 0 }
        while day < end {
            guard let nightStart = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: day),
                  let nextDay = calendar.date(byAdding: .day, value: 1, to: day),
                  let nightEnd = calendar.date(bySettingHour: 5, minute: 0, second: 0, of: nextDay) else { break }
            let s = max(nightStart, start)
            let e = min(nightEnd, end)
            if e > s { total += e.timeIntervalSince(s) }
            day = nextDay
        }
        return Int(total / 60)
    }

    /// 1勤務分の給与を計算する
    static func pay(for entry: WorkEntry, calendar: Calendar = .current) -> ShiftPay {
        guard entry.kind != .off else { return .zero }

        var result = ShiftPay()
        let worked = workedMinutes(start: entry.start, end: entry.end, breakMinutes: entry.breakMinutes)
        result.workedMinutes = worked
        result.nightMinutes = min(worked, nightMinutes(start: entry.start, end: entry.end, calendar: calendar))
        result.overtimeMinutes = max(0, worked - entry.rule.overtimeThresholdMinutes)
        result.allowance = entry.extraAllowance
        result.transport = entry.rule.transportPerDay

        switch entry.rule.payType {
        case .daily:
            result.base = entry.rule.unitPay
        case .hourly:
            let hourly = Double(entry.rule.unitPay)
            result.base = yen(hourly * Double(worked) / 60)
            if entry.rule.nightPremiumEnabled {
                result.nightPremium = yen(hourly * entry.rule.nightPremiumRate * Double(result.nightMinutes) / 60)
            }
            if entry.rule.overtimeEnabled {
                result.overtimePremium = yen(hourly * entry.rule.overtimeRate * Double(result.overtimeMinutes) / 60)
            }
        case .monthly:
            // 月給は月単位で FixedPay として計上する
            result.base = 0
        }
        return result
    }

    /// 月間集計
    static func summarize(entries: [WorkEntry],
                          fixed: [FixedPay] = [],
                          bonuses: [BonusEntry] = [],
                          calendar: Calendar = .current) -> PaySummary {
        var summary = PaySummary()
        for entry in entries {
            summary.counts[entry.kind, default: 0] += 1
            guard entry.kind != .off else { continue }
            let p = pay(for: entry, calendar: calendar)
            summary.base += p.base
            summary.nightPremium += p.nightPremium
            summary.overtimePremium += p.overtimePremium
            summary.allowance += p.allowance
            summary.transport += p.transport
            summary.workedMinutes += p.workedMinutes
            summary.byCategory[entry.categoryName, default: 0] += p.base
            summary.byWorkplace[entry.workplaceName, default: 0] += p.gross
        }
        for f in fixed {
            summary.monthlySalary += f.monthlySalary
            summary.allowance += f.allowance
            summary.transport += f.transport
            summary.byWorkplace[f.workplaceName, default: 0] += f.monthlySalary + f.allowance
        }
        for b in bonuses {
            summary.bonus += b.amount
            summary.byWorkplace[b.workplaceName, default: 0] += b.amount
        }
        return summary
    }

    /// 1円未満は四捨五入
    static func yen(_ value: Double) -> Int {
        Int(value.rounded())
    }
}
