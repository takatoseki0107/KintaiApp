import Foundation

/// 給料日の計算（0 = 月末。その月にない日付は月末にそろえる）
enum PaydayService {
    /// その月の給料日
    static func payday(day: Int, inMonthOf date: Date) -> Date {
        let first = JPDate.startOfMonth(date)
        let daysInMonth = JPDate.calendar.range(of: .day, in: .month, for: first)?.count ?? 28
        let target = day <= 0 ? daysInMonth : min(day, daysInMonth)
        return JPDate.addDays(target - 1, to: first)
    }

    static func isPayday(day: Int, on date: Date) -> Bool {
        JPDate.calendar.isDate(payday(day: day, inMonthOf: date), inSameDayAs: date)
    }

    /// 今日をふくめて、いちばん近い給料日
    static func nextPayday(day: Int, from date: Date) -> Date {
        let today = JPDate.calendar.startOfDay(for: date)
        let thisMonth = payday(day: day, inMonthOf: today)
        if thisMonth >= today { return thisMonth }
        return payday(day: day, inMonthOf: JPDate.addMonths(1, to: JPDate.startOfMonth(today)))
    }

    /// date から target まで何日か
    static func daysUntil(_ target: Date, from date: Date) -> Int {
        let cal = JPDate.calendar
        return cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: target)).day ?? 0
    }

    /// 表示用：「毎月25日」「毎月末日」
    static func label(day: Int) -> String {
        day <= 0 ? "毎月末日" : "毎月\(day)日"
    }
}
