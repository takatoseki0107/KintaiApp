import Foundation

/// 日本向けの日付ユーティリティ（月曜始まり）
enum JPDate {
    static let locale = Locale(identifier: "ja_JP")

    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ja_JP")
        c.timeZone = .current
        c.firstWeekday = 2
        return c
    }()

    static let weekdaySymbols = ["月", "火", "水", "木", "金", "土", "日"]

    private static var formatters: [String: DateFormatter] = [:]

    static func format(_ date: Date, _ pattern: String) -> String {
        if let cached = formatters[pattern] { return cached.string(from: date) }
        let f = DateFormatter()
        f.locale = locale
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = pattern
        formatters[pattern] = f
        return f.string(from: date)
    }

    /// 11月26日（木）
    static func monthDayWeek(_ date: Date) -> String { format(date, "M月d日（E）") }
    /// 2026年11月
    static func yearMonth(_ date: Date) -> String { format(date, "yyyy年M月") }
    /// 11月
    static func monthLabel(_ date: Date) -> String { format(date, "M月") }
    /// 23:40
    static func time(_ date: Date) -> String { format(date, "HH:mm") }
    /// 2026/11/26
    static func ymd(_ date: Date) -> String { format(date, "yyyy/MM/dd") }

    /// 23:40 - 翌04:30
    static func timeRange(_ start: Date, _ end: Date) -> String {
        let days = calendar.dateComponents([.day],
                                           from: calendar.startOfDay(for: start),
                                           to: calendar.startOfDay(for: end)).day ?? 0
        let endText = days >= 1 ? "翌" + time(end) : time(end)
        return "\(time(start)) - \(endText)"
    }

    /// 4時間50分
    static func duration(_ minutes: Int) -> String {
        let m = max(0, minutes)
        if m < 60 { return "\(m)分" }
        return "\(m / 60)時間" + (m % 60 == 0 ? "" : "\(m % 60)分")
    }

    static func startOfMonth(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    static func addMonths(_ value: Int, to date: Date) -> Date {
        calendar.date(byAdding: .month, value: value, to: date) ?? date
    }

    static func addDays(_ value: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: value, to: date) ?? date
    }

    static func monthInterval(_ date: Date) -> DateInterval {
        calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
    }

    static func isSameMonth(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, equalTo: b, toGranularity: .month)
    }

    /// その日の 0:00 から minutes 分後
    static func date(on day: Date, minutes: Int) -> Date {
        calendar.date(byAdding: .minute, value: minutes, to: calendar.startOfDay(for: day)) ?? day
    }

    static func minutesOfDay(_ date: Date) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// 日付と開始・終了時刻から勤務区間を作る。終了 <= 開始なら翌日終了（夜勤）。
    static func interval(day: Date, startMinutes: Int, endMinutes: Int) -> (start: Date, end: Date) {
        let s = date(on: day, minutes: startMinutes)
        var e = date(on: day, minutes: endMinutes)
        if e <= s { e = addDays(1, to: e) }
        return (s, e)
    }

    /// 月曜始まりのカレンダーグリッド（空白は nil）
    static func gridDays(for month: Date) -> [Date?] {
        let first = startOfMonth(month)
        let count = calendar.range(of: .day, in: .month, for: first)?.count ?? 30
        let weekday = calendar.component(.weekday, from: first) // 1 = 日曜
        let leading = (weekday + 5) % 7
        var days: [Date?] = Array(repeating: nil, count: leading)
        for offset in 0..<count {
            days.append(addDays(offset, to: first))
        }
        while days.count % 7 != 0 { days.append(nil) }
        return days
    }

    /// 2つの日付の間の月数（切り上げ、最低1）
    static func monthsUntil(_ date: Date, from now: Date = Date()) -> Int {
        let comps = calendar.dateComponents([.month], from: startOfMonth(now), to: startOfMonth(date))
        return max(1, (comps.month ?? 0) + 1)
    }
}
