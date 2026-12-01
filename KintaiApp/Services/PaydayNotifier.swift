import Foundation
import UserNotifications

/// 給料日の朝にお知らせする通知
@MainActor
enum PaydayNotifier {
    /// 通知する時刻（時）
    static let hour = 10
    /// 何か月先まで予約するか（iOS の予約上限 64 件に収まる範囲）
    static let monthsAhead = 6

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// 予約し直す（オフのときや勤務先がないときは全部取り消す）
    static func reschedule(workplaces: [Workplace], enabled: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard enabled, !workplaces.isEmpty else { return }

        // 同じ日が給料日の勤務先はひとつの通知にまとめる
        let now = Date()
        var namesByDay: [Date: [String]] = [:]
        for workplace in workplaces {
            for offset in 0..<monthsAhead {
                let month = JPDate.addMonths(offset, to: JPDate.startOfMonth(now))
                let day = PaydayService.payday(day: workplace.payday, inMonthOf: month)
                guard JPDate.date(on: day, minutes: hour * 60) > now else { continue }
                namesByDay[day, default: []].append(workplace.name)
            }
        }

        for (day, names) in namesByDay {
            let content = UNMutableNotificationContent()
            content.title = "今日は給料日！"
            content.body = "\(names.joined(separator: "・"))の給料日です。いつもおつかれさま！"
            content.sound = .default

            var components = JPDate.calendar.dateComponents([.year, .month, .day], from: day)
            components.hour = hour
            components.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            center.add(UNNotificationRequest(identifier: "payday-\(JPDate.ymd(day))", content: content, trigger: trigger))
        }
    }
}
