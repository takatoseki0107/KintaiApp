import SwiftUI

/// 分析・目標タブ（上部のピルで切り替え）
struct AnalysisGoalView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router

        ScreenScaffold(title: "分析・目標") {
            VStack(spacing: 0) {
                PillSegment(items: [
                    .init(value: AnalysisMode.analysis, title: "分析", icon: "chart.bar.fill"),
                    .init(value: AnalysisMode.goal, title: "目標", icon: "target")
                ], selection: $router.analysisMode)
                .padding(.horizontal, 16)
                .padding(.top, 34)
                .padding(.bottom, 2)

                Group {
                    switch router.analysisMode {
                    case .analysis:
                        AnalysisView()
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    case .goal:
                        GoalView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }
}

#Preview {
    AnalysisGoalView()
        .environment(AppRouter())
        .modelContainer(PreviewSupport.container)
}
