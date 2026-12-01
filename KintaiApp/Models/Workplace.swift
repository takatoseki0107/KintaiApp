import Foundation
import SwiftData

/// 勤務先（本業・副業など）
@Model
final class Workplace {
    var name: String = ""
    var payTypeRaw: String = "daily"
    /// 月給（給与形態が月給のとき）
    var monthlySalary: Int = 0
    /// 締め日（0 = 月末）
    var closingDay: Int = 0
    /// 給料日（0 = 月末）
    var payday: Int = 25
    var transportModeRaw: String = "disabled"
    var transportAmount: Int = 0
    /// 資格手当など、毎月固定の手当
    var monthlyAllowance: Int = 0
    /// 深夜手当（22:00〜翌5:00）を時給に加算するか
    var nightPremiumEnabled: Bool = true
    var nightPremiumRate: Double = 0.25
    /// 残業手当（1日8時間超）を時給に加算するか
    var overtimeEnabled: Bool = true
    var overtimeRate: Double = 0.25
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    /// 「サンプルデータで試す」で入れたものか（消すときの目印）
    var isSample: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \ShiftCategory.workplace)
    var categories: [ShiftCategory] = []

    @Relationship(deleteRule: .cascade, inverse: \Shift.workplace)
    var shifts: [Shift] = []

    @Relationship(deleteRule: .cascade, inverse: \Bonus.workplace)
    var bonuses: [Bonus] = []

    init(name: String, payType: PayType = .daily, sortOrder: Int = 0) {
        self.name = name
        self.payTypeRaw = payType.rawValue
        self.sortOrder = sortOrder
        self.createdAt = Date()
    }

    var payType: PayType {
        get { PayType(rawValue: payTypeRaw) ?? .daily }
        set { payTypeRaw = newValue.rawValue }
    }

    var transportMode: TransportMode {
        get { TransportMode(rawValue: transportModeRaw) ?? .disabled }
        set { transportModeRaw = newValue.rawValue }
    }

    var sortedCategories: [ShiftCategory] {
        categories.sorted { $0.sortOrder < $1.sortOrder }
    }

    var workingCategories: [ShiftCategory] {
        sortedCategories.filter { $0.kind != .off }
    }
}

/// 勤務区分（日勤・夜勤・休日出勤・休み）。勤務先ごとに単価を持つ。
@Model
final class ShiftCategory {
    var name: String = ""
    var kindRaw: String = "day"
    /// 給与単価（勤務先の給与形態が日給なら日給、時給なら時給）
    var unitPay: Int = 0
    /// 既定の開始・終了時刻（0時からの分）
    var defaultStartMinutes: Int = 540
    var defaultEndMinutes: Int = 1080
    var defaultBreakMinutes: Int = 0
    var sortOrder: Int = 0

    var workplace: Workplace?

    @Relationship(deleteRule: .nullify, inverse: \Shift.category)
    var shifts: [Shift] = []

    init(name: String,
         kind: ShiftKind,
         unitPay: Int,
         defaultStartMinutes: Int,
         defaultEndMinutes: Int,
         defaultBreakMinutes: Int,
         sortOrder: Int) {
        self.name = name
        self.kindRaw = kind.rawValue
        self.unitPay = unitPay
        self.defaultStartMinutes = defaultStartMinutes
        self.defaultEndMinutes = defaultEndMinutes
        self.defaultBreakMinutes = defaultBreakMinutes
        self.sortOrder = sortOrder
    }

    var kind: ShiftKind {
        get { ShiftKind(rawValue: kindRaw) ?? .day }
        set { kindRaw = newValue.rawValue }
    }
}

/// 賞与の記録
@Model
final class Bonus {
    var date: Date = Date()
    var amount: Int = 0
    var memo: String = ""
    var workplace: Workplace?

    init(date: Date, amount: Int, memo: String = "") {
        self.date = date
        self.amount = amount
        self.memo = memo
    }
}
