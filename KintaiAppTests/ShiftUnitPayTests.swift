import XCTest
import SwiftData
@testable import KintaiApp

/// 勤務ごとの単価：設定の単価を変えても、記録済みの勤務の金額は変わらないこと
@MainActor
final class ShiftUnitPayTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        let schema = Schema([Workplace.self, ShiftCategory.self, Shift.self, Bonus.self, SavingGoal.self])
        container = try ModelContainer(for: schema,
                                       configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
    }

    override func tearDown() async throws {
        container = nil
    }

    private func makeNightShift(_ category: ShiftCategory, workplace: Workplace, unitPay: Int?) -> Shift {
        let range = JPDate.interval(day: Date(), startMinutes: 23 * 60, endMinutes: 5 * 60)
        let shift = Shift(start: range.start, end: range.end)
        shift.unitPay = unitPay
        context.insert(shift)
        shift.workplace = workplace
        shift.category = category
        return shift
    }

    func testRecordedShiftKeepsItsUnitPayWhenSettingChanges() throws {
        let (workplace, categories) = SampleData.makeWorkplace(named: "勤務先", in: context)
        let night = try XCTUnwrap(categories[.night])
        night.unitPay = 17_000
        let december = makeNightShift(night, workplace: workplace, unitPay: night.unitPay)

        // 来月から日当が上がったので、設定の単価を変える
        night.unitPay = 18_000

        XCTAssertEqual(december.estimatedPay.gross, 17_000)
    }

    func testShiftCanHaveItsOwnUnitPay() throws {
        let (workplace, categories) = SampleData.makeWorkplace(named: "勤務先", in: context)
        let night = try XCTUnwrap(categories[.night])
        night.unitPay = 17_000

        // この日だけ 20,000 円
        let special = makeNightShift(night, workplace: workplace, unitPay: 20_000)

        XCTAssertEqual(special.estimatedPay.gross, 20_000)
    }

    func testOldShiftWithoutUnitPayUsesCategorySetting() throws {
        let (workplace, categories) = SampleData.makeWorkplace(named: "勤務先", in: context)
        let night = try XCTUnwrap(categories[.night])
        night.unitPay = 17_000

        // 単価を勤務ごとに持つ前のデータ
        let old = makeNightShift(night, workplace: workplace, unitPay: nil)

        XCTAssertEqual(old.estimatedPay.gross, 17_000)
    }
}
