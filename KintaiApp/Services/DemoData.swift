import Foundation
import SwiftData

/// 「サンプルデータで試す」用のデータ
/// はじめて触る人（業務委託の担当の方など）が、入力しなくても一通りの画面を見られるようにする。
/// 入れたものには isSample の目印を付け、あとから目印の付いたものだけ消せるようにしている。
@MainActor
enum DemoData {
    static let workplaceName = "サンプル勤務先"
    /// サンプルを入れたときに月収目標を設定したか（消すときに元に戻すため）
    private static let goalFlagKey = "demoDataSetMonthlyGoal"
    private static let demoMonthlyGoal = 400_000

    /// サンプルデータが入っているか
    static func isLoaded(in context: ModelContext) -> Bool {
        let descriptor = FetchDescriptor<Workplace>(predicate: #Predicate { $0.isSample == true })
        return ((try? context.fetchCount(descriptor)) ?? 0) > 0
    }

    /// サンプルデータを入れる（すでに入っていれば何もしない）
    static func insert(into context: ModelContext, now: Date = Date()) {
        guard !isLoaded(in: context) else { return }

        let existingCount = (try? context.fetchCount(FetchDescriptor<Workplace>())) ?? 0
        let (workplace, categories) = SampleData.makeWorkplace(named: workplaceName,
                                                               in: context,
                                                               sortOrder: existingCount)
        workplace.isSample = true

        let cal = JPDate.calendar
        let thisMonth = JPDate.startOfMonth(now)
        // 今月は今日まで＋この先1週間の予定だけ（「出た日をつける」使い方に合わせる）
        let lastPlannedDay = JPDate.addDays(7, to: cal.startOfDay(for: now))
        // 過去5か月は夜勤を少しずつ増やして、分析のグラフが右肩上がりになるようにする
        let plans: [(offset: Int, nights: Int)] = [(-5, 10), (-4, 12), (-3, 14), (-2, 16), (-1, 18), (0, 20)]

        for (offset, nights) in plans {
            let month = JPDate.addMonths(offset, to: thisMonth)
            let daysInMonth = cal.range(of: .day, in: .month, for: month)?.count ?? 30
            let dayShiftDays = [6, 13, 20, 27].filter { $0 <= daysInMonth }
            let candidates = (1...daysInMonth).filter { !dayShiftDays.contains($0) }
            let nightDays = SampleDataPick.pick(nights, from: candidates)

            for day in 1...daysInMonth {
                let date = JPDate.addDays(day - 1, to: month)
                if date > lastPlannedDay { break }

                let kind: ShiftKind
                if dayShiftDays.contains(day) {
                    kind = .day
                } else if nightDays.contains(day) {
                    kind = .night
                } else {
                    continue  // 休みの日は何もつけない
                }
                guard let category = categories[kind] else { continue }
                let range = JPDate.interval(day: date,
                                            startMinutes: category.defaultStartMinutes,
                                            endMinutes: category.defaultEndMinutes)
                let shift = Shift(start: range.start, end: range.end,
                                  breakMinutes: category.defaultBreakMinutes)
                shift.unitPay = category.unitPay
                context.insert(shift)
                shift.workplace = workplace
                shift.category = category
            }
        }

        // 貯金目標（猫がゴールに向かって走る画面用）
        let goal = SavingGoal(name: "バイク購入",
                              targetAmount: 500_000,
                              savedAmount: 354_000,
                              deadline: JPDate.addMonths(4, to: thisMonth),
                              monthlyTarget: 48_700,
                              symbolName: "motorcycle")
        goal.isSample = true
        context.insert(goal)

        // 月収目標が未設定なら、達成率も見えるように仮で入れておく
        let defaults = UserDefaults.standard
        if defaults.integer(forKey: StorageKey.monthlyIncomeGoal) == 0 {
            defaults.set(demoMonthlyGoal, forKey: StorageKey.monthlyIncomeGoal)
            defaults.set(true, forKey: goalFlagKey)
        }

        try? context.save()
    }

    /// サンプルデータだけを消す（自分で入れたデータはそのまま）
    static func remove(from context: ModelContext) {
        let workplaces = (try? context.fetch(FetchDescriptor<Workplace>(
            predicate: #Predicate { $0.isSample == true }))) ?? []
        for workplace in workplaces {
            for shift in workplace.shifts { context.delete(shift) }
            for bonus in workplace.bonuses { context.delete(bonus) }
            for category in workplace.categories { context.delete(category) }
            context.delete(workplace)
        }

        let goals = (try? context.fetch(FetchDescriptor<SavingGoal>(
            predicate: #Predicate { $0.isSample == true }))) ?? []
        for goal in goals { context.delete(goal) }

        // サンプル用に入れた月収目標は元に戻す（自分で変えていたらそのまま）
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: goalFlagKey) {
            if defaults.integer(forKey: StorageKey.monthlyIncomeGoal) == demoMonthlyGoal {
                defaults.set(0, forKey: StorageKey.monthlyIncomeGoal)
            }
            defaults.removeObject(forKey: goalFlagKey)
        }

        try? context.save()
    }
}
