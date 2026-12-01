import SwiftUI
import SwiftData

/// Xcode プレビュー用のメモリ内データ
@MainActor
enum PreviewSupport {
    static let container: ModelContainer = {
        let schema = Schema([Workplace.self, ShiftCategory.self, Shift.self, Bonus.self, SavingGoal.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            SampleData.seed(into: container.mainContext, includeSamples: true)
            return container
        } catch {
            fatalError("Preview container error: \(error)")
        }
    }()
}
