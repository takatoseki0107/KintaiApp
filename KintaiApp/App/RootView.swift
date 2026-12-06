import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(StorageKey.paydayNotification) private var paydayNotification = false
    @AppStorage(StorageKey.breakDefaultZeroMigrated) private var breakDefaultZeroMigrated = false
    @AppStorage(StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    /// 起動したときだけ出すタイトル画面（ほかのアプリから戻ってきたときは出さない）
    @State private var showsSplash = true

    var body: some View {
        @Bindable var router = router

        VStack(spacing: 0) {
            Group {
                switch router.tab {
                case .home: HomeView()
                case .shift: ShiftCalendarView()
                case .analysis: AnalysisGoalView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selection: $router.tab)
        }
        .background(Palette.ink.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
        .overlay {
            // はじめて起動したときだけ、ようこそ画面を重ねて出す
            if !hasCompletedOnboarding {
                OnboardingView {
                    withAnimation(.easeInOut(duration: 0.35)) { hasCompletedOnboarding = true }
                }
                .transition(.opacity)
            }
        }
        .overlay {
            // 起動時のタイトル画面（ようこそ画面よりも手前に出す）
            if showsSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.35)) { showsSplash = false }
                }
                .transition(.opacity)
            }
        }
        .task {
            migrateBreakDefaultIfNeeded()
            snapshotShiftUnitPay()
            refreshPaydayNotifications()
        }
        .onChange(of: scenePhase) { _, phase in
            // アプリに戻ってきたときに、給料日の通知を最新の設定で予約し直す
            if phase == .active { refreshPaydayNotifications() }
        }
    }
}

extension RootView {
    /// 給料日の通知を予約し直す（以前のバージョンで予約された通知もここで消える）
    private func refreshPaydayNotifications() {
        let workplaces = (try? context.fetch(FetchDescriptor<Workplace>())) ?? []
        PaydayNotifier.reschedule(workplaces: workplaces, enabled: paydayNotification)
    }

    /// 単価を勤務ごとに持つ前に記録した勤務に、今の設定の単価を書き込む
    /// （このあと設定の単価を変えても、これまでの勤務の金額が変わらないようにする）
    private func snapshotShiftUnitPay() {
        let descriptor = FetchDescriptor<Shift>(predicate: #Predicate { $0.unitPay == nil })
        let shifts = (try? context.fetch(descriptor)) ?? []
        guard !shifts.isEmpty else { return }
        for shift in shifts {
            guard let category = shift.category else { continue }
            shift.unitPay = category.unitPay
        }
        try? context.save()
    }

    /// 休憩の初期値を「0分」に変えたので、以前の既定値（60分）のまま作られた区分を一度だけ0分にそろえる
    private func migrateBreakDefaultIfNeeded() {
        guard !breakDefaultZeroMigrated else { return }
        let categories = (try? context.fetch(FetchDescriptor<ShiftCategory>())) ?? []
        for category in categories where category.defaultBreakMinutes == 60 {
            category.defaultBreakMinutes = 0
        }
        try? context.save()
        breakDefaultZeroMigrated = true
    }
}

#Preview {
    RootView()
        .environment(AppRouter())
        .modelContainer(PreviewSupport.container)
}
