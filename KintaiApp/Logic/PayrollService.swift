import Foundation
import SwiftData

struct MonthAmount: Identifiable {
    let month: Date
    let gross: Int
    var id: Date { month }
}

/// SwiftData のモデルから給与集計を組み立てる
@MainActor
enum PayrollService {
    static func shifts(_ all: [Shift], inMonthOf date: Date) -> [Shift] {
        let interval = JPDate.monthInterval(date)
        return all.filter { $0.start >= interval.start && $0.start < interval.end }
    }

    /// 指定月の給与集計。勤務は開始日の月に計上する。
    static func summary(month date: Date,
                        shifts all: [Shift],
                        workplaces: [Workplace],
                        bonuses: [Bonus],
                        until cutoff: Date? = nil) -> PaySummary {
        let interval = JPDate.monthInterval(date)
        var monthShifts = shifts(all, inMonthOf: date)
        // cutoff を指定したときは、その時点までに終わった勤務だけ（＝もう稼いだ分）
        if let cutoff { monthShifts = monthShifts.filter { $0.end <= cutoff } }

        var fixed: [FixedPay] = []
        for wp in workplaces {
            let hasWork = monthShifts.contains {
                !$0.isOff && $0.workplace?.persistentModelID == wp.persistentModelID
            }
            let salary = wp.payType == .monthly ? wp.monthlySalary : 0
            let allowance = (hasWork || wp.payType == .monthly) ? wp.monthlyAllowance : 0
            let transport = (hasWork && wp.transportMode == .perMonth) ? wp.transportAmount : 0
            if salary + allowance + transport > 0 {
                fixed.append(FixedPay(workplaceName: wp.name,
                                      monthlySalary: salary,
                                      allowance: allowance,
                                      transport: transport))
            }
        }

        let bonusEntries = bonuses
            .filter { bonus in
                bonus.date >= interval.start && bonus.date < interval.end && bonus.date <= (cutoff ?? .distantFuture)
            }
            .map { BonusEntry(workplaceName: $0.workplace?.name ?? "その他", amount: $0.amount) }

        return PayrollCalculator.summarize(entries: monthShifts.map(\.workEntry),
                                           fixed: fixed,
                                           bonuses: bonusEntries,
                                           calendar: JPDate.calendar)
    }

    /// その年（1〜12月）の額面合計
    static func annualGross(year date: Date,
                            shifts: [Shift],
                            workplaces: [Workplace],
                            bonuses: [Bonus]) -> [MonthAmount] {
        let year = JPDate.calendar.component(.year, from: date)
        return (1...12).compactMap { m -> MonthAmount? in
            guard let month = JPDate.calendar.date(from: DateComponents(year: year, month: m, day: 1)) else { return nil }
            let gross = summary(month: month, shifts: shifts, workplaces: workplaces, bonuses: bonuses).gross
            return MonthAmount(month: month, gross: gross)
        }
    }
}
