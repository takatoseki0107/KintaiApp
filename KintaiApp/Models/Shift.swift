import Foundation
import SwiftData

/// 勤務の記録
@Model
final class Shift {
    /// 予定の開始・終了（夜勤は終了が翌日になる）
    var start: Date = Date()
    var end: Date = Date()
    var breakMinutes: Int = 0
    var memo: String = ""
    /// このシフトだけに付く手当（資格・特別手当など）
    var extraAllowance: Int = 0
    /// この勤務の単価（日給 or 時給）。記録したときの金額を勤務ごとに持つので、
    /// あとから設定の単価を変えても、記録済みの勤務の金額は変わらない。
    /// nil は単価を持つ前の古いデータ（勤務区分の単価を使う）
    var unitPay: Int?

    var createdAt: Date = Date()

    var workplace: Workplace?
    var category: ShiftCategory?

    init(start: Date, end: Date, breakMinutes: Int = 0, memo: String = "", extraAllowance: Int = 0) {
        self.start = start
        self.end = end
        self.breakMinutes = breakMinutes
        self.memo = memo
        self.extraAllowance = extraAllowance
        self.createdAt = Date()
    }
}

extension Shift {
    var kind: ShiftKind { category?.kind ?? .day }
    var isOff: Bool { kind == .off }
    var title: String { category?.name ?? kind.label }

    // MARK: - 給与計算用の値

    var payRule: PayRule {
        let wp = workplace
        return PayRule(
            payType: wp?.payType ?? .daily,
            unitPay: unitPay ?? category?.unitPay ?? 0,
            nightPremiumEnabled: wp?.nightPremiumEnabled ?? false,
            nightPremiumRate: wp?.nightPremiumRate ?? 0.25,
            overtimeEnabled: wp?.overtimeEnabled ?? false,
            overtimeRate: wp?.overtimeRate ?? 0.25,
            transportPerDay: wp?.transportMode == .perDay ? (wp?.transportAmount ?? 0) : 0
        )
    }

    var workEntry: WorkEntry {
        WorkEntry(
            start: start,
            end: max(end, start),
            breakMinutes: breakMinutes,
            kind: kind,
            categoryName: title,
            workplaceName: workplace?.name ?? "未設定",
            rule: payRule,
            extraAllowance: extraAllowance
        )
    }

    var estimatedPay: ShiftPay {
        PayrollCalculator.pay(for: workEntry, calendar: JPDate.calendar)
    }
}
