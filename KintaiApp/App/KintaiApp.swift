import SwiftUI
import SwiftData

@main
struct KintaiMainApp: App {
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .preferredColorScheme(.light)
                .tint(Palette.ink)
        }
        .modelContainer(for: [
            Workplace.self,
            ShiftCategory.self,
            Shift.self,
            Bonus.self,
            SavingGoal.self
        ])
    }
}
