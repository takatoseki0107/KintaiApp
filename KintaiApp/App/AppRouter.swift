import SwiftUI
import Observation

enum AppTab: Int, CaseIterable, Identifiable {
    case home
    case shift
    case analysis
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: return "ホーム"
        case .shift: return "カレンダー"
        case .analysis: return "分析"
        case .settings: return "設定"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .shift: return "calendar"
        case .analysis: return "chart.bar"
        case .settings: return "gearshape"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home: return "house.fill"
        case .shift: return "calendar"
        case .analysis: return "chart.bar.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

enum AnalysisMode: Hashable {
    case analysis
    case goal
}

/// タブ間の画面遷移を管理する
@Observable
final class AppRouter {
    var tab: AppTab = .home
    var analysisMode: AnalysisMode = .analysis

    func open(_ tab: AppTab) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
            self.tab = tab
        }
    }
}
