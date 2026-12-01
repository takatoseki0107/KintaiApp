import XCTest
@testable import KintaiApp

final class PayrollCalculatorTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func entry(_ start: Date, minutes: Int, breakMinutes: Int = 0,
                       kind: ShiftKind = .day, rule: PayRule, allowance: Int = 0) -> WorkEntry {
        WorkEntry(start: start,
                  end: start.addingTimeInterval(TimeInterval(minutes * 60)),
                  breakMinutes: breakMinutes,
                  kind: kind,
                  categoryName: kind.label,
                  workplaceName: "本業",
                  rule: rule,
                  extraAllowance: allowance)
    }

    // MARK: - 仕様書の計算例

    /// 夜勤 18,000円 × 24回 ＋ 日勤 8,000円 × 4回 ＝ 464,000円
    func testSpecSampleIs464000() {
        let night = PayRule(payType: .daily, unitPay: 18_000)
        let day = PayRule(payType: .daily, unitPay: 8_000)
        var entries: [WorkEntry] = []
        for i in 0..<24 {
            entries.append(entry(date(2026, 11, 1 + i, 23, 40), minutes: 290, kind: .night, rule: night))
        }
        for i in 0..<4 {
            entries.append(entry(date(2026, 11, 26 + i, 10, 0), minutes: 300, kind: .day, rule: day))
        }

        let summary = PayrollCalculator.summarize(entries: entries, calendar: calendar)

        XCTAssertEqual(summary.gross, 464_000)
        XCTAssertEqual(summary.count(.night), 24)
        XCTAssertEqual(summary.count(.day), 4)
        XCTAssertEqual(summary.workCount, 28)
        XCTAssertEqual(summary.byCategory["夜勤"], 432_000)
        XCTAssertEqual(summary.byCategory["日勤"], 32_000)
    }

    // MARK: - 深夜時間

    func testNightMinutesAcrossMidnight() {
        // 23:40〜翌4:30 は全て深夜帯 = 290分
        let minutes = PayrollCalculator.nightMinutes(start: date(2026, 11, 26, 23, 40),
                                                     end: date(2026, 11, 27, 4, 30),
                                                     calendar: calendar)
        XCTAssertEqual(minutes, 290)
    }

    func testNightMinutesPartialOverlap() {
        // 20:00〜23:00 → 22:00以降の60分
        XCTAssertEqual(PayrollCalculator.nightMinutes(start: date(2026, 11, 1, 20, 0),
                                                      end: date(2026, 11, 1, 23, 0),
                                                      calendar: calendar), 60)
        // 3:00〜9:00 → 5:00までの120分
        XCTAssertEqual(PayrollCalculator.nightMinutes(start: date(2026, 11, 2, 3, 0),
                                                      end: date(2026, 11, 2, 9, 0),
                                                      calendar: calendar), 120)
        // 日勤は0分
        XCTAssertEqual(PayrollCalculator.nightMinutes(start: date(2026, 11, 2, 9, 0),
                                                      end: date(2026, 11, 2, 18, 0),
                                                      calendar: calendar), 0)
    }

    // MARK: - 時給

    func testHourlyWithNightPremium() {
        // 時給1,200円 22:00〜翌7:00 休憩60分 → 実働8h、深夜7h(=420分)
        let rule = PayRule(payType: .hourly, unitPay: 1_200, nightPremiumEnabled: true)
        let pay = PayrollCalculator.pay(for: entry(date(2026, 11, 1, 22, 0), minutes: 540, breakMinutes: 60,
                                                   kind: .night, rule: rule),
                                        calendar: calendar)
        XCTAssertEqual(pay.workedMinutes, 480)
        XCTAssertEqual(pay.nightMinutes, 420)
        XCTAssertEqual(pay.base, 9_600)
        XCTAssertEqual(pay.nightPremium, 2_100) // 1,200 × 0.25 × 7h
        XCTAssertEqual(pay.gross, 11_700)
    }

    func testHourlyOvertime() {
        // 時給1,000円 9:00〜20:00 休憩60分 → 実働10h、残業2h
        let rule = PayRule(payType: .hourly, unitPay: 1_000, overtimeEnabled: true)
        let pay = PayrollCalculator.pay(for: entry(date(2026, 11, 3, 9, 0), minutes: 660, breakMinutes: 60, rule: rule),
                                        calendar: calendar)
        XCTAssertEqual(pay.workedMinutes, 600)
        XCTAssertEqual(pay.overtimeMinutes, 120)
        XCTAssertEqual(pay.base, 10_000)
        XCTAssertEqual(pay.overtimePremium, 500)
    }

    func testHourlyRoundsToYen() {
        // 時給1,111円 × 50分 = 925.83… → 926円
        let rule = PayRule(payType: .hourly, unitPay: 1_111)
        let pay = PayrollCalculator.pay(for: entry(date(2026, 11, 3, 9, 0), minutes: 50, rule: rule),
                                        calendar: calendar)
        XCTAssertEqual(pay.base, 926)
    }

    // MARK: - その他

    func testOffDayIsZeroButCounted() {
        let rule = PayRule(payType: .daily, unitPay: 18_000)
        let off = entry(date(2026, 11, 5, 0, 0), minutes: 0, kind: .off, rule: rule)
        let summary = PayrollCalculator.summarize(entries: [off], calendar: calendar)
        XCTAssertEqual(summary.gross, 0)
        XCTAssertEqual(summary.count(.off), 1)
        XCTAssertEqual(summary.workCount, 0)
    }

    func testBreakLongerThanShiftDoesNotGoNegative() {
        XCTAssertEqual(PayrollCalculator.workedMinutes(start: date(2026, 11, 1, 9, 0),
                                                       end: date(2026, 11, 1, 10, 0),
                                                       breakMinutes: 90), 0)
    }

    func testTransportIsSeparatedFromGross() {
        let rule = PayRule(payType: .daily, unitPay: 10_000, transportPerDay: 500)
        let pay = PayrollCalculator.pay(for: entry(date(2026, 11, 1, 9, 0), minutes: 480, rule: rule, allowance: 1_000),
                                        calendar: calendar)
        XCTAssertEqual(pay.gross, 11_000)
        XCTAssertEqual(pay.total, 11_500)
    }

    func testFixedPayAndBonusAreAdded() {
        let summary = PayrollCalculator.summarize(
            entries: [],
            fixed: [FixedPay(workplaceName: "本業", monthlySalary: 250_000, allowance: 10_000, transport: 12_000)],
            bonuses: [BonusEntry(workplaceName: "本業", amount: 300_000)],
            calendar: calendar)
        XCTAssertEqual(summary.gross, 560_000)
        XCTAssertEqual(summary.transport, 12_000)
        XCTAssertEqual(summary.totalPayment, 572_000)
        XCTAssertEqual(summary.byWorkplace["本業"], 560_000)
    }
}

final class JPDateTests: XCTestCase {
    func testOvernightIntervalEndsNextDay() {
        let day = JPDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 26))!
        let range = JPDate.interval(day: day, startMinutes: 23 * 60 + 40, endMinutes: 4 * 60 + 30)
        XCTAssertEqual(range.end.timeIntervalSince(range.start), 290 * 60)
        XCTAssertEqual(JPDate.timeRange(range.start, range.end), "23:40 - 翌04:30")
    }

    func testGridStartsOnMonday() {
        // 2026年11月1日は日曜日 → 月曜始まりのグリッドでは先頭に6つの空白
        let month = JPDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 1))!
        let grid = JPDate.gridDays(for: month)
        XCTAssertEqual(grid.prefix(6).compactMap { $0 }.count, 0)
        XCTAssertNotNil(grid[6])
        XCTAssertEqual(grid.count % 7, 0)
    }

    func testSamplePickIsEven() {
        let picked = SampleDataPick.pick(24, from: Array(1...26))
        XCTAssertEqual(picked.count, 24)
    }
}

final class PaydayServiceTests: XCTestCase {
    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        JPDate.calendar.date(from: DateComponents(year: y, month: m, day: d))!
    }

    func testMonthEndAndClamp() {
        // 月末（0）は 2月なら28日
        XCTAssertTrue(PaydayService.isPayday(day: 0, on: date(2027, 2, 28)))
        // 31日払いは 11月なら30日にそろえる
        XCTAssertTrue(PaydayService.isPayday(day: 31, on: date(2026, 11, 30)))
        XCTAssertFalse(PaydayService.isPayday(day: 25, on: date(2026, 11, 24)))
    }

    func testNextPayday() {
        // 12/1 から見た 25日払い → 12/25、24日後
        let next = PaydayService.nextPayday(day: 25, from: date(2026, 12, 1))
        XCTAssertTrue(JPDate.calendar.isDate(next, inSameDayAs: date(2026, 12, 25)))
        XCTAssertEqual(PaydayService.daysUntil(next, from: date(2026, 12, 1)), 24)
        // 当日は今日を返す
        let today = PaydayService.nextPayday(day: 25, from: date(2026, 12, 25))
        XCTAssertEqual(PaydayService.daysUntil(today, from: date(2026, 12, 25)), 0)
        // 過ぎていたら翌月
        let after = PaydayService.nextPayday(day: 25, from: date(2026, 12, 26))
        XCTAssertTrue(JPDate.calendar.isDate(after, inSameDayAs: date(2027, 1, 25)))
    }
}
