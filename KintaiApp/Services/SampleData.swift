import Foundation
import SwiftData

/// Xcode プレビュー用のサンプルデータ（モックアップと同じ数値になるように作成）
@MainActor
enum SampleData {
    /// 既定の勤務先と勤務区分を作る
    @discardableResult
    static func makeWorkplace(named name: String,
                              in context: ModelContext,
                              sortOrder: Int = 0) -> (Workplace, [ShiftKind: ShiftCategory]) {
        let wp = Workplace(name: name, payType: .daily, sortOrder: sortOrder)
        wp.transportMode = .perMonth
        wp.transportAmount = 12_000
        wp.payday = 25
        context.insert(wp)

        let defs: [(String, ShiftKind, Int, Int, Int, Int)] = [
            ("日勤", .day, 8_000, 10 * 60, 15 * 60, 0),
            ("夜勤", .night, 18_000, 23 * 60 + 40, 4 * 60 + 30, 0),
            ("休日出勤", .holiday, 12_000, 10 * 60, 15 * 60, 0),
            ("休み", .off, 0, 0, 0, 0)
        ]
        var map: [ShiftKind: ShiftCategory] = [:]
        for (index, d) in defs.enumerated() {
            let category = ShiftCategory(name: d.0, kind: d.1, unitPay: d.2,
                                         defaultStartMinutes: d.3, defaultEndMinutes: d.4,
                                         defaultBreakMinutes: d.5, sortOrder: index)
            context.insert(category)
            category.workplace = wp
            map[d.1] = category
        }
        return (wp, map)
    }

    static func seed(into context: ModelContext, includeSamples: Bool) {
        let (workplace, categories) = makeWorkplace(named: "本業", in: context)
        guard includeSamples else {
            try? context.save()
            return
        }

        let cal = JPDate.calendar
        let now = Date()
        let thisMonth = JPDate.startOfMonth(now)
        // 過去5か月＋今月＋来月の予定。夜勤回数を増やして右肩上がりのグラフにする
        // （今月は 夜勤18,000円×24回 ＋ 日勤8,000円×4回 ＝ 464,000円）
        let plans: [(offset: Int, nights: Int)] = [(-5, 10), (-4, 12), (-3, 14), (-2, 16), (-1, 18), (0, 24), (1, 22)]

        for (offset, nights) in plans {
            let month = JPDate.addMonths(offset, to: thisMonth)
            let daysInMonth = cal.range(of: .day, in: .month, for: month)?.count ?? 30
            let dayShiftDays = [6, 13, 20, 27].filter { $0 <= daysInMonth }
            let candidates = (1...daysInMonth).filter { !dayShiftDays.contains($0) }
            let nightDays = SampleDataPick.pick(nights, from: candidates)

            for day in 1...daysInMonth {
                let date = JPDate.addDays(day - 1, to: month)
                let kind: ShiftKind
                if dayShiftDays.contains(day) {
                    kind = .day
                } else if nightDays.contains(day) {
                    kind = .night
                } else if offset >= 0 {
                    kind = .off
                } else {
                    continue
                }
                guard let category = categories[kind] else { continue }
                let range = kind == .off
                    ? (start: cal.startOfDay(for: date), end: cal.startOfDay(for: date))
                    : JPDate.interval(day: date,
                                      startMinutes: category.defaultStartMinutes,
                                      endMinutes: category.defaultEndMinutes)
                let shift = Shift(start: range.start, end: range.end, breakMinutes: category.defaultBreakMinutes)
                context.insert(shift)
                shift.workplace = workplace
                shift.category = category
            }
        }

        let goal = SavingGoal(name: "バイク購入",
                              targetAmount: 500_000,
                              savedAmount: 354_000,
                              deadline: JPDate.addMonths(4, to: thisMonth),
                              monthlyTarget: 48_700,
                              symbolName: "motorcycle")
        context.insert(goal)

        let bonus = Bonus(date: JPDate.addDays(9, to: JPDate.addMonths(1, to: thisMonth)),
                          amount: 200_000,
                          memo: "賞与（予定）")
        context.insert(bonus)
        bonus.workplace = workplace

        try? context.save()
    }

}

/// list から n 個を均等に選ぶ（サンプル作成用）
enum SampleDataPick {
    static func pick(_ n: Int, from list: [Int]) -> Set<Int> {
        guard n < list.count else { return Set(list) }
        guard n > 0 else { return [] }
        var result = Set<Int>()
        for i in 0..<n {
            let index = Int((Double(i) * Double(list.count) / Double(n)).rounded(.down))
            result.insert(list[min(index, list.count - 1)])
        }
        return result
    }
}
