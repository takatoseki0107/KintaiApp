import XCTest
import SwiftData
@testable import KintaiApp

/// 「サンプルデータで試す」：入れる・消すが、自分で入れたデータに影響しないこと
@MainActor
final class DemoDataTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private var savedMonthlyGoal: Any?

    override func setUp() async throws {
        let schema = Schema([Workplace.self, ShiftCategory.self, Shift.self, Bonus.self, SavingGoal.self])
        container = try ModelContainer(for: schema,
                                       configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        // テスト中に月収目標を書き換えるので、元の値を退避しておく
        savedMonthlyGoal = UserDefaults.standard.object(forKey: StorageKey.monthlyIncomeGoal)
        UserDefaults.standard.set(0, forKey: StorageKey.monthlyIncomeGoal)
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(savedMonthlyGoal, forKey: StorageKey.monthlyIncomeGoal)
        container = nil
    }

    func testInsertAddsSampleWorkplaceShiftsAndGoal() throws {
        DemoData.insert(into: context)

        XCTAssertTrue(DemoData.isLoaded(in: context))
        let workplaces = try context.fetch(FetchDescriptor<Workplace>())
        XCTAssertEqual(workplaces.map(\.name), [DemoData.workplaceName])
        // 過去5か月分の勤務が入っている（夜勤10〜18回＋日勤4回 × 5か月）
        XCTAssertGreaterThan(try context.fetchCount(FetchDescriptor<Shift>()), 80)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SavingGoal>()), 1)
        // 月収目標が未設定なら、達成率が見えるように仮の目標が入る
        XCTAssertGreaterThan(UserDefaults.standard.integer(forKey: StorageKey.monthlyIncomeGoal), 0)
    }

    func testInsertTwiceDoesNotDuplicate() throws {
        DemoData.insert(into: context)
        let shiftCount = try context.fetchCount(FetchDescriptor<Shift>())

        DemoData.insert(into: context)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Workplace>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Shift>()), shiftCount)
    }

    func testRemoveKeepsUserData() throws {
        // 自分で登録した勤務先と勤務
        let (mine, categories) = SampleData.makeWorkplace(named: "自分の勤務先", in: context)
        let myShift = Shift(start: Date(), end: Date().addingTimeInterval(3_600), breakMinutes: 0)
        context.insert(myShift)
        myShift.workplace = mine
        myShift.category = categories[.day]
        let myGoal = SavingGoal(name: "旅行", targetAmount: 100_000)
        context.insert(myGoal)
        try context.save()

        DemoData.insert(into: context)
        DemoData.remove(from: context)

        XCTAssertFalse(DemoData.isLoaded(in: context))
        XCTAssertEqual(try context.fetch(FetchDescriptor<Workplace>()).map(\.name), ["自分の勤務先"])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Shift>()), 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<SavingGoal>()).map(\.name), ["旅行"])
        // 仮で入れた月収目標は元（未設定）に戻る
        XCTAssertEqual(UserDefaults.standard.integer(forKey: StorageKey.monthlyIncomeGoal), 0)
    }
}
